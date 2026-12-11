//
//  WayfolioApp.swift
//  Wayfolio
//
//  Created by ZAKA on 11/19/26.
//

import GoogleSignIn
import SwiftData
import SwiftUI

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
        Self.seedGuestContent(modelContainer.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            AppGate(mapModel: mapModel)
                .environment(mapModel)
        }
        .modelContainer(modelContainer)
    }
}

/// Shows the map only after sign-in, email verification, and a username.
struct AppGate: View {
    @Bindable var mapModel: MapModel
    @Environment(\.modelContext) private var modelContext
    @State private var session = AuthSession()

    var body: some View {
        Group {
            switch session.phase {
            case .loading:
                ProgressView()
            case .signedOut:
                SignInView()
            case .verifyEmail:
                VerifyEmailView()
            case .setupProfile:
                ProfileSetupView()
            case .ready:
                Home(mapModel: mapModel)
            case .unavailable(let message):
                ServiceUnavailableView(message: message)
            }
        }
        .environment(session)
        .onOpenURL { url in
            GIDSignIn.sharedInstance.handle(url)
        }
        .task {
            session.start(in: modelContext)
        }
    }
}

private extension WayfolioApp {
    /// Inserts the guest's published sample the first time the store is empty.
    /// The signed-in user's own adventures are created after they set a username.
    static func seedGuestContent(_ context: ModelContext) {
        seedUnownedEmptyAdventure(in: context)
        try? context.save()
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
    }
}
