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
    /// Nil in previews and unit tests, which drive their own engine.
    private let syncEngine: SyncEngine?
    @State private var mapModel = MapModel()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppPreferenceKey.darkMode) private var darkMode: Bool?
    @AppStorage(AppPreferenceKey.language) private var language: String?

    init() {
        let environment = ProcessInfo.processInfo.environment
        #if DEBUG && targetEnvironment(simulator)
        if let name = environment["WAYFOLIO_PROMO_SCREEN"], let screen = PromoDemo.Screen(rawValue: name) {
            let demoMap = MapModel()
            do {
                modelContainer = try PromoDemo.makeContainer(screen: screen, map: demoMap)
            } catch {
                fatalError("Could not create promo demo: \(error)")
            }
            _mapModel = State(initialValue: demoMap)
            syncEngine = nil
            return
        }
        #endif
        #if DEBUG
        if environment["WAYFOLIO_SAMPLE_DATA"] == "da-vinci-code" {
            let sample = SampleData.shared
            let demoMap = MapModel()
            demoMap.select(sample.featuredAdventure)
            demoMap.navigationPath.append(sample.featuredAdventure)
            demoMap.sheetDetent = .large
            _mapModel = State(initialValue: demoMap)
            modelContainer = sample.modelContainer
            syncEngine = nil
            return
        }
        if environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            modelContainer = SampleData.shared.modelContainer
            syncEngine = nil
            return
        }
        #endif
        let isTesting = environment["XCTestConfigurationFilePath"] != nil
        // UI tests drive the real app against the emulators, starting signed out with an empty store.
        let isUITesting = environment["WAYFOLIO_UI_TESTING"] == "1"
        FirebaseRemote.configure(useEmulators: isTesting || isUITesting || environment["WAYFOLIO_EMULATORS"] == "1")
        if isUITesting { FirebaseRemote.endPersistedSession() }

        let schema = Schema([
            Adventure.self,
            Clue.self,
            PointLeg.self,
            Route.self,
            User.self,
            Waypoint.self
        ])
        let configuration: ModelConfiguration
        if isTesting || isUITesting {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else {
            Self.removeLegacyStore()
            configuration = ModelConfiguration(schema: schema, url: URL.applicationSupportDirectory.appending(path: "Wayfolio-sync.store"))
        }

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
        User.ensureLocal(in: modelContainer.mainContext)
        try? modelContainer.mainContext.save()
        syncEngine = isTesting ? nil : SyncEngine(container: modelContainer)
        syncEngine?.start()
    }

    var body: some Scene {
        WindowGroup {
            Home(mapModel: mapModel, preferredTheme: darkMode.map { $0 ? .dark : .light })
                .environment(mapModel)
                .environment(syncEngine)
                .transformEnvironment(\.locale) { locale in
                    if let language {
                        locale = Locale(identifier: language)
                    }
                }
        }
        .modelContainer(modelContainer)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { syncEngine?.foreground() }
        }
    }

    /// The sync upgrade starts from an empty store. The old one only held development data.
    private static func removeLegacyStore() {
        let base = URL.applicationSupportDirectory.appending(path: "Wayfolio.store").path()
        for suffix in ["", "-wal", "-shm"] {
            try? FileManager.default.removeItem(atPath: base + suffix)
        }
    }
}

nonisolated enum AppPreferenceKey {
    static let darkMode = "wayfolio.darkMode"
    static let language = "wayfolio.language"
}

nonisolated extension String {
    /// Like `String(localized:)`, but in the language picked in Settings.
    ///
    /// SwiftUI `Text` follows the in-app language through the environment locale, while
    /// `String(localized:)` always uses the system language. This keeps both in step.
    init(appLocalized resource: LocalizedStringResource) {
        var resource = resource
        if let language = UserDefaults.standard.string(forKey: AppPreferenceKey.language) {
            resource.locale = Locale(identifier: language)
        }
        self.init(localized: resource)
    }
}
