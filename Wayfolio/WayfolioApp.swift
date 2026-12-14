//
//  WayfolioApp.swift
//  Wayfolio
//
//  Created by ZAKA on 11/19/26.
//

import SwiftData
import SwiftUI

/// The app's entry point.
@main
struct WayfolioApp: App {
    let modelContainer: ModelContainer
    @State private var mapModel = MapModel()
    @AppStorage(AppPreferenceKey.darkMode) private var darkMode: Bool?
    @AppStorage(AppPreferenceKey.language) private var language: String?

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            modelContainer = SampleData.shared.modelContainer
            return
        }
        #endif

        let schema = Schema([
            Adventure.self,
            Clue.self,
            PointLeg.self,
            Route.self,
            User.self,
            Waypoint.self
        ])
        let storeURL = URL.applicationSupportDirectory.appending(path: "Wayfolio.store")
        let configuration = ModelConfiguration(schema: schema, url: storeURL)

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // If a schema change cannot load the existing store, delete
            // Application Support/Wayfolio.store (and -wal/-shm) locally, then relaunch.
            fatalError("Could not create ModelContainer: \(error)")
        }
        Self.seedGuestContent(modelContainer.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            Home(mapModel: mapModel, preferredTheme: darkMode.map { $0 ? .dark : .light })
                .environment(mapModel)
                .transformEnvironment(\.locale) { locale in
                    if let language {
                        locale = Locale(identifier: language)
                    }
                }
        }
        .modelContainer(modelContainer)
    }
}

enum AppPreferenceKey {
    static let darkMode = "wayfolio.darkMode"
    static let language = "wayfolio.language"
}

private extension WayfolioApp {
    /// Inserts the local profile, the Da Vinci sample, and the guest's published sample.
    static func seedGuestContent(_ context: ModelContext) {
        let owner = User.ensureLocal(in: context)
        seedDaVinciSampleIfNeeded(owner: owner, in: context)
        seedUnownedEmptyAdventure(in: context)
        try? context.save()
    }

    /// Gives the local user The Da Vinci Code once. A later delete stays deleted.
    static func seedDaVinciSampleIfNeeded(owner: User, in context: ModelContext) {
        let seededKey = "wayfolio.seededDaVinciSample"
        let title = "The Da Vinci Code"
        var descriptor = FetchDescriptor<Adventure>(predicate: #Predicate { $0.title == title })
        descriptor.fetchLimit = 1
        if (try? context.fetch(descriptor).first) != nil {
            UserDefaults.standard.set(true, forKey: seededKey)
            return
        }
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        context.insert(Adventure.createSampleAdventure(owner: owner))
        UserDefaults.standard.set(true, forKey: seededKey)
    }

    /// Adds an empty adventure owned by another user, so Search can show items the local user does not own.
    static func seedUnownedEmptyAdventure(in context: ModelContext) {
        let username = User.otherUsername
        var descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.username == username })
        descriptor.fetchLimit = 1
        let otherOwner: User
        if let existing = try? context.fetch(descriptor).first {
            otherOwner = existing
        } else {
            otherOwner = User.otherSample
            context.insert(otherOwner)
        }
        if otherOwner.myAdventures.isEmpty {
            context.insert(Adventure.createEmptyAdventure(owner: otherOwner))
        }
        if !otherOwner.myAdventures.contains(where: \.isPublished) {
            context.insert(Adventure.createGuestAdventure(owner: otherOwner))
        }
        let coverKey = "wayfolio.otherUserCover"
        if !UserDefaults.standard.bool(forKey: coverKey), let cover = Adventure.otherUserCoverData() {
            let guestID = User.guestUID
            let adventures = (try? context.fetch(FetchDescriptor<Adventure>())) ?? []
            for adventure in adventures where adventure.creator.uid == guestID && adventure.cover != nil {
                adventure.cover = cover
            }
            UserDefaults.standard.set(true, forKey: coverKey)
        }
    }
}
