//
//  WayfolioApp.swift
//  Wayfolio
//
//  Created by ZAKA on 11/19/26.
//

import SwiftUI
import SwiftData

/// The app's entry point.
@main
struct WayfolioApp: App {
    let modelContainer: ModelContainer
    @State private var mapModel = MapModel()

    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    init() {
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
        Self.seedIfEmpty(modelContainer.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            Home(mapModel: mapModel)
                .environment(mapModel)
        }
        .modelContainer(modelContainer)
    }

    /// Inserts sample users and adventures the first time the on-disk store is empty.
    private static func seedIfEmpty(_ context: ModelContext) {
        let owner = User.ensureLocal(in: context)
        let count = (try? context.fetchCount(FetchDescriptor<Adventure>())) ?? 0
        if count == 0 {
            context.insert(Adventure.createSampleAdventure(owner: owner))
        }
        seedUnownedEmptyAdventure(in: context)
        try? context.save()
    }

    /// Adds an empty adventure owned by another user, so Search can show items the local user does not own.
    private static func seedUnownedEmptyAdventure(in context: ModelContext) {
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
    }
}
