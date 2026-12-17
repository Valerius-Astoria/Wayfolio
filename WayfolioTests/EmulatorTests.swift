import class FirebaseAuth.Auth
import FirebaseFirestore
import Foundation
import SwiftData
import Testing
import UIKit
@testable import Wayfolio

/// End-to-end sync against the Firebase Emulator Suite.
///
/// Run with `firebase emulators:exec --only auth,firestore,storage` and
/// `TEST_RUNNER_WAYFOLIO_EMULATORS=1` set for `xcodebuild test`.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["WAYFOLIO_EMULATORS"] == "1"), .serialized)
struct EmulatorTests {
    private static let projectID = "wayfolio-2868b"
    private static let bucket = "wayfolio-2868b.firebasestorage.app"

    /// Status code of an admin read of a Firestore document, which bypasses the rules.
    private func documentStatus(_ path: String) async throws -> Int {
        var request = URLRequest(url: try #require(URL(string:
            "http://127.0.0.1:8080/v1/projects/\(Self.projectID)/databases/(default)/documents/\(path)")))
        request.setValue("Bearer owner", forHTTPHeaderField: "Authorization")
        return (try await URLSession.shared.data(for: request).1 as? HTTPURLResponse)?.statusCode ?? 0
    }

    /// Number of documents in a collection, read as admin.
    private func documentCount(_ path: String) async throws -> Int {
        var request = URLRequest(url: try #require(URL(string:
            "http://127.0.0.1:8080/v1/projects/\(Self.projectID)/databases/(default)/documents/\(path)")))
        request.setValue("Bearer owner", forHTTPHeaderField: "Authorization")
        let data = try await URLSession.shared.data(for: request).0
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return (json?["documents"] as? [Any])?.count ?? 0
    }

    /// Number of Storage objects under `prefix`, read as admin.
    private func objectCount(_ prefix: String) async throws -> Int {
        let query = prefix.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? prefix
        var request = URLRequest(url: try #require(URL(string:
            "http://127.0.0.1:9199/v0/b/\(Self.bucket)/o?prefix=\(query)")))
        request.setValue("Bearer owner", forHTTPHeaderField: "Authorization")
        let data = try await URLSession.shared.data(for: request).0
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return (json?["items"] as? [Any])?.count ?? 0
    }

    /// Whether one Storage object exists, read as admin.
    private func objectExists(_ path: String) async throws -> Bool {
        let name = path.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? path
        var request = URLRequest(url: try #require(URL(string: "http://127.0.0.1:9199/v0/b/\(Self.bucket)/o/\(name)")))
        request.setValue("Bearer owner", forHTTPHeaderField: "Authorization")
        return (try await URLSession.shared.data(for: request).1 as? HTTPURLResponse)?.statusCode == 200
    }

    /// Polls until `condition` holds, for changes that arrive through listeners.
    private func eventually(_ condition: () async throws -> Bool) async throws -> Bool {
        for _ in 0..<60 {
            if try await condition() { return true }
            try await Task.sleep(for: .milliseconds(250))
        }
        return try await condition()
    }

    private func jpeg(_ color: UIColor) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).jpegData(withCompressionQuality: 0.8) { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    /// An adventure that passes `canPublish`: cover, type, and a route with two stops.
    @discardableResult
    private func publishableAdventure(owner: User, in context: ModelContext) throws -> Adventure {
        let adventure = Adventure(title: "Public Walk", subtitle: "Two stops", intro: "See the river\n#walk",
                                  types: [.anime], cover: jpeg(.systemTeal), owner: owner, creator: owner)
        context.insert(adventure)
        adventure.advisories = [Advisory(order: 0, icon: "sun.max", body: "Bring water")]
        let route = Route(name: "Morning", brief: nil, intro: nil, on: 1, in: adventure)
        context.insert(route)
        for (index, name) in ["Bridge", "Tower"].enumerated() {
            let schedule = Schedule(startHour: 9 + index, startMinute: 0, endHour: 10 + index, endMinute: 0)
            let stop = Waypoint(name: name, schedule: schedule, latitude: 35 + Double(index) / 100, longitude: 139,
                                order: index, route: route)
            context.insert(stop)
            context.insert(Clue(clueName: "Look up", detail: "Count the arches.", waypoint: stop, order: 0))
        }
        try context.save()
        route.rebuildLegs()
        try context.save()
        return adventure
    }

    /// A fresh device: an in-memory store with an empty guest and a started engine.
    private func makeDevice() throws -> (ModelContainer, SyncEngine) {
        let container = try makeContainer()
        User.ensureLocal(in: container.mainContext)
        try container.mainContext.save()
        let engine = SyncEngine(container: container)
        return (container, engine)
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Adventure.self, Clue.self, PointLeg.self, Route.self, User.self, Waypoint.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    /// Creates an account whose email is already verified, as the rules require.
    private func createVerifiedUser(email: String, password: String) async throws {
        let base = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1"
        let signUp = try await post("\(base)/accounts:signUp?key=emulator",
                                    ["email": email, "password": password, "returnSecureToken": true])
        let localId = try #require(signUp["localId"] as? String)
        _ = try await post("\(base)/projects/\(Self.projectID)/accounts:update",
                           ["localId": localId, "emailVerified": true], admin: true)
    }

    private func post(_ url: String, _ body: [String: Any], admin: Bool = false) async throws -> [String: Any] {
        var request = URLRequest(url: try #require(URL(string: url)))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if admin { request.setValue("Bearer owner", forHTTPHeaderField: "Authorization") }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        #expect((response as? HTTPURLResponse)?.statusCode == 200, "\(String(decoding: data, as: UTF8.self))")
        return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    }

    @Test func savesAndReconnectionSyncWithoutManualPush() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)
        let (container, engine) = try makeDevice()
        try engine.cancelVerification()
        engine.start()
        try await engine.signIn(email: email, password: password)
        let uid = try #require(engine.uid)
        let context = container.mainContext
        let me = User.ensureLocal(in: context)
        let replica = Replica(container)
        let remote = FirebaseRemote()
        let profile = remote.profile(uid)
        // The account is usable as soon as its data is loaded. The first upload runs in the background.
        let initialUploadFinished = try await eventually {
            try await profile.getDocument(source: .server).data()?["username"] as? String == ""
        }
        try #require(initialUploadFinished)
        // An older client has set a handle. A profile save must preserve it.
        try await profile.updateData(["username": "prior_handle", "updatedAt": FieldValue.serverTimestamp()])

        me.nickname = "First edit"
        try context.save()
        #expect(try await eventually { await !replica.hasPendingWork() })
        #expect(try await remote.fetchAccount(uid: uid).profile?.payload.nickname == "First edit")
        #expect(try await profile.getDocument(source: .server).data()?["username"] as? String == "prior_handle")

        await engine.setNetworkEnabled(false, includingFirestore: false)
        me.nickname = "Offline edit"
        try context.save()
        #expect(try await eventually { engine.status == .waitingToSync })
        #expect(await replica.hasPendingWork())
        await engine.setNetworkEnabled(true, includingFirestore: false)
        #expect(try await eventually { await !replica.hasPendingWork() })
        #expect(try await remote.fetchAccount(uid: uid).profile?.payload.nickname == "Offline edit")
        _ = try await engine.signOut(discardingUnsyncedChanges: true)
    }

    @Test func automaticSyncSendsOrderRepairsMadeByTheListener() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)
        let (container, engine) = try makeDevice()
        try engine.cancelVerification()
        engine.start()
        try await engine.signIn(email: email, password: password)
        let uid = try #require(engine.uid)
        let context = container.mainContext
        let me = User.ensureLocal(in: context)
        let adventure = Adventure(title: "Walk", subtitle: nil, intro: "", owner: me, creator: me)
        context.insert(adventure)
        let route = Route(name: "Day 1", brief: nil, intro: nil, on: 1, order: 0, in: adventure)
        context.insert(route)
        try context.save()
        #expect(await engine.pushNow())

        // Simulate another device leaving a gap. No further UI save should be necessary.
        let remote = FirebaseRemote()
        var edit = RecordDTO(route)
        edit.payload.order = 3
        edit.mutation = UUID()
        _ = try await remote.push(edit, uid: uid)
        #expect(try await eventually {
            let snapshot = try await remote.fetchAccount(uid: uid)
            return snapshot.adventures.joined().first { $0.id == route.id }?.payload.order == 0
        })
        #expect(try await engine.signOut() == .signedOut)
    }

    @Test func signOutSavesAndUploadsTheLastEditBeforeWiping() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)
        let (container, engine) = try makeDevice()
        try engine.cancelVerification()
        engine.start()
        try await engine.signIn(email: email, password: password)
        let context = container.mainContext
        context.autosaveEnabled = false
        let me = User.ensureLocal(in: context)
        me.nickname = "Last edit"
        let logout = Task.immediate { try await engine.signOut() }
        // A second edit arrives while sign-out is checking the outbox.
        me.motto = "One more change"
        #expect(try await logout.value == .signedOut)

        try await engine.signIn(email: email, password: password)
        #expect(User.ensureLocal(in: context).nickname == "Last edit")
        #expect(User.ensureLocal(in: context).motto == "One more change")
        _ = try await engine.signOut(discardingUnsyncedChanges: true)
    }

    @Test func rejectedOnlineWriteStaysLocalUntilCorrectedAndSynced() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)
        let (container, engine) = try makeDevice()
        try engine.cancelVerification()
        engine.start()
        try await engine.signIn(email: email, password: password)
        let uid = try #require(engine.uid)
        let context = container.mainContext
        let me = User.ensureLocal(in: context)
        let replica = Replica(container)

        // The profile rule rejects nicknames longer than 128 characters, even online.
        me.nickname = String(repeating: "a", count: 129)
        #expect(try await engine.signOut() == .unsyncedChanges)
        #expect(engine.uid == uid)
        #expect(await replica.hasPendingWork())
        me.nickname = "Corrected"
        try context.save()
        #expect(try await eventually { await !replica.hasPendingWork() })
        #expect(try await FirebaseRemote().fetchAccount(uid: uid).profile?.payload.nickname == "Corrected")
        #expect(try await engine.signOut() == .signedOut)
    }

    @Test func signOutWipesLocalAccountDataAndLeavesTheCloudUntouched() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)

        let container = try makeContainer()
        let context = container.mainContext
        let engine = SyncEngine(container: container)
        try engine.cancelVerification() // Drop any Firebase session left in the simulator keychain.
        User.ensureLocal(in: context)
        try context.save()
        engine.start()
        try await engine.signIn(email: email, password: password)
        let uid = try #require(engine.uid)

        // A synced baseline.
        let me = User.ensureLocal(in: context)
        let adventure = Adventure(title: "Baseline", subtitle: nil, intro: "Cloud copy", types: [.movie],
                                  owner: me, creator: me)
        context.insert(adventure)
        let route = Route(name: "Day 1", brief: nil, intro: nil, on: 1, in: adventure)
        context.insert(route)
        me.pinnedAdventureIDs = [adventure.id]
        try context.save()
        #expect(await engine.pushNow(), "Baseline should reach the emulator")
        let adventureID = adventure.id
        let routeID = route.id
        // Public adventures from other accounts are cached even on a fresh device.
        let privateAdventure = FetchDescriptor<Adventure>(predicate: #Predicate { $0.id == adventureID })
        let privateRoute = FetchDescriptor<Route>(predicate: #Predicate { $0.id == routeID })

        // Offline edits.
        await engine.setNetworkEnabled(false)
        adventure.title = "Offline edit"
        adventure.tombstone()
        try context.save()

        // The final push fails, so the user is asked. Cancelling keeps everything.
        #expect(try await engine.signOut() == .unsyncedChanges)
        #expect(engine.uid == uid)
        #expect(try context.fetchCount(privateAdventure) == 1)
        #expect(try context.fetchCount(privateRoute) == 1)

        // Confirming discards the local account data without touching the cloud.
        #expect(try await engine.signOut(discardingUnsyncedChanges: true) == .signedOut)
        #expect(engine.account == .guest)
        let locals = try context.fetch(FetchDescriptor<User>(predicate: #Predicate { $0.isLocal }))
        #expect(locals.count == 1)
        #expect(locals.first?.uid == nil)
        #expect(locals.first?.pinnedAdventureIDs.isEmpty == true)
        #expect(try context.fetchCount(privateAdventure) == 0)
        #expect(try context.fetchCount(privateRoute) == 0)

        // Reconnect and read the cloud through a fresh device.
        await engine.setNetworkEnabled(true)
        engine.foreground()
        try await Task.sleep(for: .seconds(1))
        #expect(engine.account == .guest)
        #expect(Auth.auth().currentUser == nil)
        #expect(try context.fetchCount(privateAdventure) == 0)
        let other = try makeContainer()
        let second = SyncEngine(container: other)
        User.ensureLocal(in: other.mainContext)
        try other.mainContext.save()
        try await second.signIn(email: email, password: password)
        let restored = try other.mainContext.fetch(FetchDescriptor<Adventure>(predicate: #Predicate { $0.id == adventureID }))
        #expect(restored.count == 1, "Signing out must not delete cloud data")
        #expect(restored.first?.title == "Baseline", "The discarded offline edit must not reach the cloud")
        #expect(restored.first?.deletedAt == nil)
        #expect(restored.first?.routes.count == 1)
        #expect(User.ensureLocal(in: other.mainContext).pinnedAdventureIDs == [adventureID])
        _ = try await second.signOut(discardingUnsyncedChanges: true)
    }

    @Test func verifiedSignInStaysOnCredentialsWhenFirestoreWasUnreachable() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)
        let (container, engine) = try makeDevice()
        try engine.cancelVerification()
        let context = container.mainContext
        let guest = User.ensureLocal(in: context)
        guest.nickname = "My offline profile"
        try context.save()

        // Auth still works, but Firestore is unreachable even with a working local network.
        let firestore = Firestore.firestore()
        try await firestore.disableNetwork()
        do {
            try await engine.signIn(email: email, password: password)
            Issue.record("Attaching the account unexpectedly succeeded without Firestore")
        } catch {
            #expect(engine.account == .guest)
            #expect(Auth.auth().currentUser == nil)
            #expect(engine.uid == nil)
            #expect(guest.uid == nil)
            #expect(guest.nickname == "My offline profile")
        }
        try await firestore.enableNetwork()

        // Submitting the same credentials works after the connection comes back.
        try await engine.signIn(email: email, password: password)
        let uid = try #require(engine.uid)
        #expect(Auth.auth().currentUser?.uid == uid)
        #expect(User.ensureLocal(in: context).uid == uid)
        #expect(try await engine.signOut(discardingUnsyncedChanges: true) == .signedOut)
    }

    @Test func offlinePublishWaitsThenGuestsCanReadIt() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)

        let container = try makeContainer()
        let context = container.mainContext
        let author = SyncEngine(container: container)
        try author.cancelVerification()
        User.ensureLocal(in: context)
        try context.save()
        author.start()
        try await author.signIn(email: email, password: password)

        let me = User.ensureLocal(in: context)
        let cover = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).jpegData(withCompressionQuality: 0.8) { context in
            UIColor.systemTeal.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let adventure = Adventure(title: "Public Walk", subtitle: "Two stops", intro: "See the river\n#walk",
                                  types: [.anime], cover: cover, owner: me, creator: me)
        context.insert(adventure)
        adventure.advisories = [Advisory(order: 0, icon: "sun.max", body: "Bring water")]
        let route = Route(name: "Morning", brief: nil, intro: nil, on: 1, in: adventure)
        context.insert(route)
        for (index, name) in ["Bridge", "Tower"].enumerated() {
            let schedule = Schedule(startHour: 9 + index, startMinute: 0, endHour: 10 + index, endMinute: 0)
            let stop = Waypoint(name: name, schedule: schedule, latitude: 35 + Double(index) / 100, longitude: 139,
                                order: index, route: route)
            context.insert(stop)
            context.insert(Clue(clueName: "Look up", detail: "Count the arches.", waypoint: stop, order: 0))
        }
        try context.save()
        route.rebuildLegs()
        try context.save()

        // Publishing offline only queues the release.
        await author.setNetworkEnabled(false)
        #expect(adventure.publish())
        #expect(adventure.isPublicationPending)
        #expect(!adventure.isPublished)
        await author.setNetworkEnabled(true)
        #expect(await author.pushNow(), "The queued release should upload once online")
        #expect(adventure.isPublished)
        #expect(!adventure.isPublicationPending)
        let adventureID = adventure.id

        // A guest on another device, never signed in.
        #expect(try await author.signOut() == .signedOut)
        let guestContainer = try makeContainer()
        User.ensureLocal(in: guestContainer.mainContext)
        try guestContainer.mainContext.save()
        let guest = SyncEngine(container: guestContainer)
        guest.start()
        var cached: Adventure?
        for _ in 0..<40 where cached == nil {
            try await Task.sleep(for: .milliseconds(250))
            cached = try guestContainer.mainContext.fetch(
                FetchDescriptor<Adventure>(predicate: #Predicate { $0.id == adventureID })
            ).first
        }
        let published = try #require(cached, "Guests read publicAdventures without signing in")
        #expect(published.isPublished)
        #expect(published.title == "Public Walk")
        #expect(published.cover != nil, "Published covers are publicly readable")
        #expect(published.orderedWaypoints.map(\.name) == ["Bridge", "Tower"])
        #expect(!published.canEdit)
        #expect(guest.account == .guest)
    }

    @Test func concurrentEditsOnTwoDevicesMergeFieldByField() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)

        // Device A creates and syncs an adventure.
        let (containerA, deviceA) = try makeDevice()
        try deviceA.cancelVerification()
        deviceA.start()
        try await deviceA.signIn(email: email, password: password)
        let uid = try #require(deviceA.uid)
        let contextA = containerA.mainContext
        let adventure = try publishableAdventure(owner: User.ensureLocal(in: contextA), in: contextA)
        let routeID = try #require(adventure.routes.first?.id)
        #expect(await deviceA.pushNow())

        // Device B launches with the same account and pulls it.
        let (containerB, deviceB) = try makeDevice()
        deviceB.start()
        let contextB = containerB.mainContext
        let routeOnB = { try contextB.fetch(FetchDescriptor<Route>(predicate: #Predicate { $0.id == routeID })).first }
        #expect(try await eventually {
            let stops = try routeOnB()?.waypoints.count
            return deviceB.uid == uid && stops == 2
        })
        let routeB = try #require(try routeOnB())

        // A edits offline while B edits other fields of the same records and syncs first.
        await deviceA.setNetworkEnabled(false, includingFirestore: false)
        let routeA = try #require(adventure.routes.first)
        routeA.title = "Day One"
        routeA.orderedWaypoints[0].isChecked = true
        try contextA.save()

        routeB.subtitle = "Afternoon"
        routeB.orderedWaypoints[1].isChecked = true
        try contextB.save()
        #expect(await deviceB.pushNow())

        // A reconnects. Its push conflicts and merges instead of overwriting B.
        await deviceA.setNetworkEnabled(true, includingFirestore: false)
        #expect(await deviceA.pushNow())

        let routeOnA = { try contextA.fetch(FetchDescriptor<Route>(predicate: #Predicate { $0.id == routeID })).first }
        #expect(try await eventually {
            let route = try routeOnA()
            return route?.subtitle == "Afternoon" && route?.orderedWaypoints.map(\.isChecked) == [true, true]
        }, "A keeps its title and gains B's subtitle and check-in")
        #expect(try routeOnA()?.title == "Day One")
        #expect(try await eventually {
            let route = try routeOnB()
            return route?.title == "Day One" && route?.orderedWaypoints.map(\.isChecked) == [true, true]
        }, "B receives A's title and check-in")
        #expect(try routeOnB()?.subtitle == "Afternoon")

        _ = try await deviceB.signOut(discardingUnsyncedChanges: true)
        _ = try await deviceA.signOut(discardingUnsyncedChanges: true)
    }

    @Test func deletingTheAccountRemovesItsCloudData() async throws {
        let email = "wayfolio-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"
        try await createVerifiedUser(email: email, password: password)

        let (container, engine) = try makeDevice()
        let context = container.mainContext
        try engine.cancelVerification()
        engine.start()
        try await engine.signIn(email: email, password: password)
        let uid = try #require(engine.uid)
        let me = User.ensureLocal(in: context)
        me.avatar = jpeg(.systemPink)
        let adventure = try publishableAdventure(owner: me, in: context)
        #expect(adventure.publish())
        #expect(await engine.pushNow())
        let adventureID = adventure.id.uuidString

        #expect(try await documentStatus("users/\(uid)") == 200)
        #expect(try await documentStatus("publicAdventures/\(adventureID)") == 200)
        #expect(try await objectCount("covers/\(uid)/") == 1)
        #expect(try await objectCount("releases/\(uid)/") == 1)
        #expect(try await objectExists("avatars/\(uid)"))

        // A wrong password deletes nothing and keeps the session.
        await #expect(throws: (any Error).self) { try await engine.deleteAccount(.password("wrong-password")) }
        #expect(engine.uid == uid)
        #expect(try await documentStatus("users/\(uid)") == 200)

        try await engine.deleteAccount(.password(password))
        #expect(engine.account == .guest)
        let locals = try context.fetch(FetchDescriptor<User>(predicate: #Predicate { $0.isLocal }))
        #expect(locals.count == 1 && locals.first?.uid == nil)
        #expect(locals.first?.myAdventures.isEmpty == true)

        #expect(try await documentStatus("users/\(uid)") == 404)
        #expect(try await documentCount("users/\(uid)/adventures") == 0)
        #expect(try await documentCount("users/\(uid)/adventures/\(adventureID)/items") == 0)
        #expect(try await documentCount("users/\(uid)/progress") == 0)
        #expect(try await documentStatus("publicAdventures/\(adventureID)") == 404)
        #expect(try await documentCount("publicAdventures/\(adventureID)/authors/\(uid)/releases") == 0)
        #expect(try await objectCount("covers/\(uid)/") == 0)
        #expect(try await objectCount("clues/\(uid)/") == 0)
        #expect(try await objectCount("releases/\(uid)/") == 0)
        #expect(try await !objectExists("avatars/\(uid)"))

        await #expect(throws: (any Error).self, "The Firebase user is gone") {
            try await engine.signIn(email: email, password: password)
        }
    }

    @Test func signInWithAppleSyncsAndCanDeleteTheAccount() async throws {
        // The Auth emulator accepts unsigned ID tokens written as JSON claims.
        let subject = "apple-\(UUID().uuidString.prefix(8).lowercased())"
        let rawNonce = AppleNonce.random()
        let claims: [String: Any] = [
            "sub": subject, "email": "\(subject)@privaterelay.appleid.com", "email_verified": true,
            "nonce": AppleNonce.sha256(rawNonce)
        ]
        let idToken = String(decoding: try JSONSerialization.data(withJSONObject: claims), as: UTF8.self)

        let (container, engine) = try makeDevice()
        try engine.cancelVerification()
        engine.start()
        var name = PersonNameComponents()
        name.givenName = "Ada"
        name.familyName = "Lovelace"
        try await engine.signInWithApple(idToken: idToken, rawNonce: rawNonce, fullName: name)
        let uid = try #require(engine.uid, "Apple sign-in needs no email verification")
        #expect(engine.signInMethod == .apple)
        #expect(User.ensureLocal(in: container.mainContext).nickname == "Ada Lovelace", "A new account takes Apple's name")

        // The rules accept the apple.com provider for private writes.
        #expect(await engine.pushNow())
        #expect(try await documentStatus("users/\(uid)") == 200)

        try await engine.deleteAccount(.apple(idToken: idToken, rawNonce: rawNonce, authorizationCode: nil))
        #expect(engine.account == .guest)
        #expect(try await documentStatus("users/\(uid)") == 404)
    }
}
