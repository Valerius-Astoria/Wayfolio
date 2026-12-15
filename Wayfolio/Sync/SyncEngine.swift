import FirebaseAuth
import FirebaseFirestore
import Foundation
import Network
import Observation
import SwiftData

/// Replicates SwiftData to Firebase. Views never wait on it: a save is done once SwiftData commits.
///
/// Signed-in users push dirty records and listen to their private data.
/// Everyone, including guests, listens to `publicAdventures`.
@Observable
final class SyncEngine {
    enum Status: Equatable {
        case idle, syncing, waitingToSync
        case error(String)
    }

    enum Account: Equatable {
        case guest
        /// Registered with email but not verified yet. Data stays local until verification.
        case unverified(email: String)
        case signedIn(uid: String, email: String?)
    }

    enum SignOutResult {
        case signedOut
        /// The final push failed. Ask before discarding, then call `signOut(discardingUnsyncedChanges: true)`.
        case unsyncedChanges
    }

    private(set) var status: Status = .idle
    private(set) var account: Account = .guest
    private(set) var isOnline = true
    /// True while the sign-out wipe deletes the account's records. Views holding them should step aside.
    private(set) var isResetting = false

    var uid: String? {
        if case .signedIn(let uid, _) = account { uid } else { nil }
    }

    let container: ModelContainer
    @ObservationIgnored private let replica: Replica
    @ObservationIgnored private let remote = FirebaseRemote()
    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var publicListener: ListenerRegistration?
    @ObservationIgnored private var privateListeners: [ListenerRegistration] = []
    @ObservationIgnored private var itemListeners: [UUID: ListenerRegistration] = [:]
    @ObservationIgnored private var remoteState = RemoteState()
    @ObservationIgnored private var listings: [Listing] = []
    /// Bumped whenever a session ends, so late callbacks from it are dropped.
    @ObservationIgnored private var session = 0
    @ObservationIgnored private var scheduledPush: (deadline: ContinuousClock.Instant, task: Task<Void, Never>)?
    @ObservationIgnored private var activePush: Task<Bool, Never>?
    @ObservationIgnored private var saveGeneration = 0
    @ObservationIgnored private var pullTask: Task<Void, Never>?
    @ObservationIgnored private var publicTask: Task<Void, Never>?
    @ObservationIgnored private var failures = 0
    @ObservationIgnored private var forcedOffline = false

    /// The latest server state of the private listeners.
    private struct RemoteState {
        var profile: RecordDTO?
        var roots: [UUID: RecordDTO] = [:]
        var items: [UUID: [RecordDTO]] = [:]
        var progress: [UUID: RecordDTO] = [:]
    }

    init(container: ModelContainer) {
        self.container = container
        replica = Replica(container)
    }

    // MARK: - Lifecycle

    func start() {
        let context = container.mainContext
        observers.append(Self.stageOnSave(context) { [weak self] in self?.isResetting != true })
        observers.append(NotificationCenter.default.addObserver(
            forName: ModelContext.didSave, object: context, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.didSaveChanges() }
        })
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in self?.setReachable(path.status == .satisfied) }
        }
        monitor.start(queue: DispatchQueue(label: "Wayfolio.SyncEngine.path"))
        attachPublic()
        Task { await restoreSession() }
    }

    /// Marks changed records dirty as part of every save of `context`, including autosaves.
    static func stageOnSave(_ context: ModelContext, when shouldStage: @escaping () -> Bool = { true }) -> NSObjectProtocol {
        NotificationCenter.default.addObserver(forName: ModelContext.willSave, object: context, queue: nil) { _ in
            MainActor.assumeIsolated {
                guard shouldStage() else { return }
                User.ensureLocal(in: context).stageChanges(in: context)
            }
        }
    }

    /// Call when the app returns to the foreground.
    func foreground() {
        switch account {
        case .unverified:
            Task { try? await checkVerification() }
        case .guest where Auth.auth().currentUser != nil:
            // A verified session found while offline at launch attaches once we can reach the server.
            Task { await restoreSession() }
        default:
            break
        }
        attachPublic()
        schedulePush(after: .zero)
    }

    private func setReachable(_ reachable: Bool) {
        let online = reachable && !forcedOffline
        guard online != isOnline else { return }
        isOnline = online
        if online {
            attachPublic()
            schedulePush(after: .zero)
        } else if uid != nil {
            status = .waitingToSync
        }
    }

    /// Simulates losing the network, for tests. Firestore's network is process-wide, so tests
    /// that run two engines as two devices take only this engine offline (`includingFirestore: false`).
    func setNetworkEnabled(_ enabled: Bool, includingFirestore: Bool = true) async {
        forcedOffline = !enabled
        if includingFirestore {
            if enabled {
                try? await remote.db.enableNetwork()
            } else {
                try? await remote.db.disableNetwork()
            }
        }
        setReachable(enabled)
    }

    private func restoreSession() async {
        guard account == .guest else { return }
        let local = User.ensureLocal(in: container.mainContext)
        guard let user = Auth.auth().currentUser else {
            if let uid = local.uid {
                // Local account data but no Firebase session. Keep the data and ask to sign in again.
                account = .signedIn(uid: uid, email: nil)
                status = .error(SyncFailure.unavailable.localizedDescription)
            }
            return
        }
        if !isVerified(user) {
            account = .unverified(email: user.email ?? "")
            return
        }
        if local.uid == user.uid {
            account = .signedIn(uid: user.uid, email: user.email)
            try? await replica.rescan()
            await startPrivateSync(uid: user.uid)
        } else if local.uid == nil, isOnline {
            try? await activate(user)
        }
    }

    // MARK: - Auth

    func register(email: String, password: String) async throws {
        guard isOnline else { throw SyncFailure.offline }
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        try await result.user.sendEmailVerification()
        account = .unverified(email: email)
    }

    func signIn(email: String, password: String) async throws {
        guard isOnline else { throw SyncFailure.offline }
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        guard isVerified(result.user) else {
            account = .unverified(email: email)
            throw SyncFailure.verification
        }
        try await activate(result.user)
    }

    func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws {
        guard isOnline else { throw SyncFailure.offline }
        let credential = OAuthProvider.appleCredential(withIDToken: idToken, rawNonce: rawNonce, fullName: fullName)
        let result = try await Auth.auth().signIn(with: credential)
        try await activate(result.user, suggestedName: fullName.map {
            PersonNameComponentsFormatter.localizedString(from: $0, style: .default)
        })
    }

    /// Reloads the Firebase user and finishes signing in once the email is verified.
    func checkVerification() async throws {
        guard isOnline else { throw SyncFailure.offline }
        guard let user = Auth.auth().currentUser else { account = .guest; return }
        try await user.reload()
        guard let fresh = Auth.auth().currentUser, isVerified(fresh) else { throw SyncFailure.verification }
        try await activate(fresh)
    }

    func resendVerification() async throws {
        guard isOnline else { throw SyncFailure.offline }
        try await Auth.auth().currentUser?.sendEmailVerification()
    }

    /// Leaves the unverified state. Nothing was attached, so nothing local is touched.
    func cancelVerification() {
        try? Auth.auth().signOut()
        account = .guest
    }

    private func isVerified(_ user: FirebaseAuth.User) -> Bool {
        user.isEmailVerified || user.providerData.contains { $0.providerID == "apple.com" }
    }

    /// Attaches the uid to the local guest and merges the account's cloud records.
    private func activate(_ user: FirebaseAuth.User, suggestedName: String? = nil) async throws {
        do {
            // Refresh so the token carries `email_verified`, which the rules require.
            _ = try await user.getIDTokenResult(forcingRefresh: true)
            let snapshot = try await remote.fetchAccount(uid: user.uid)
            let stale = await replica.staleIDs(profile: snapshot.profile, adventures: snapshot.adventures, uid: user.uid)
            let profile = try await withImage(snapshot.profile, ids: stale)
            var groups = [[RecordDTO]]()
            for group in snapshot.adventures {
                groups.append(try await remote.attachImages(group, ids: stale))
            }
            try await replica.apply(uid: user.uid, profile: profile, adventures: groups, attaching: true)
            refreshMainContext()
        } catch {
            try? Auth.auth().signOut()
            account = .guest
            throw error
        }
        account = .signedIn(uid: user.uid, email: user.email)
        let local = User.ensureLocal(in: container.mainContext)
        if let suggestedName, !suggestedName.isEmpty, local.nickname == String(appLocalized: "Guest") {
            local.nickname = suggestedName
            try? container.mainContext.save()
        }
        try? await replica.rescan()
        await startPrivateSync(uid: user.uid)
    }

    /// Pushes pending work, then listens. Listening first would race the first writes:
    /// a listener that reads a document as missing while it is being committed can keep
    /// that stale view (seen with the emulator's transaction timestamps).
    private func startPrivateSync(uid: String) async {
        await pushNow()
        guard self.uid == uid else { return }
        attachPrivate(uid: uid)
    }

    // MARK: - Sign-out

    /// Signs out and returns the device to a fresh guest.
    ///
    /// Unsynced work gets one final push. If that fails, nothing is discarded until the
    /// caller confirms. The wipe deletes local records only and never sends deletions.
    func signOut(discardingUnsyncedChanges: Bool = false, beforeWipe: () -> Void = {}) async -> SignOutResult {
        if uid != nil, !discardingUnsyncedChanges {
            // The outbox uses a separate context and cannot see edits awaiting autosave.
            let context = container.mainContext
            let deadline = ContinuousClock.now + .seconds(20)
            let session = self.session
            while true {
                do {
                    if context.hasChanges { try context.save() }
                } catch {
                    status = .error(error.userMessage)
                    return .unsyncedChanges
                }
                let generation = saveGeneration
                let pending = await replica.hasPendingWork()
                guard session == self.session else { return .unsyncedChanges }
                // Both saved and unsaved edits can arrive across an await.
                if !pending, generation == saveGeneration, !context.hasChanges { break }
                guard ContinuousClock.now < deadline else { return .unsyncedChanges }
                if pending {
                    guard isOnline, await finalPush(until: deadline), session == self.session else {
                        return .unsyncedChanges
                    }
                }
            }
        }
        // Listeners stop before the wipe, so no remote change lands in the next session.
        stopSession()
        isResetting = true
        defer { isResetting = false }
        beforeWipe()
        try? wipeAccountData()
        try? Auth.auth().signOut()
        account = .guest
        status = .idle
        failures = 0
        attachPublic()
        return .signedOut
    }

    // MARK: - Account deletion

    enum SignInMethod { case password, apple }

    /// Proof of identity, collected right before deleting the account.
    enum Reauthentication {
        case password(String)
        /// A fresh Sign in with Apple. Its authorization code revokes the app's Apple tokens.
        case apple(idToken: String, rawNonce: String, authorizationCode: String?)
    }

    /// How the signed-in account proves its identity, which decides the deletion prompt.
    var signInMethod: SignInMethod? {
        guard uid != nil, let user = Auth.auth().currentUser else { return nil }
        return user.providerData.contains { $0.providerID == "apple.com" } ? .apple : .password
    }

    /// Permanently deletes the account: its cloud records, publications, images
    /// and Firebase user, then this device's copy. Needs the network.
    ///
    /// Nothing is deleted unless reauthentication succeeds. If cloud deletion fails part way,
    /// sync resumes and the user can try again. Local data is wiped only after the account is gone.
    func deleteAccount(_ proof: Reauthentication, beforeWipe: () -> Void = {}) async throws {
        guard let uid, let user = Auth.auth().currentUser, user.uid == uid else { throw SyncFailure.unavailable }
        guard isOnline else { throw SyncFailure.offline }
        switch proof {
        case .password(let password):
            guard let email = user.email else { throw SyncFailure.unavailable }
            try await user.reauthenticate(with: EmailAuthProvider.credential(withEmail: email, password: password))
        case .apple(let idToken, let rawNonce, _):
            try await user.reauthenticate(with: OAuthProvider.appleCredential(withIDToken: idToken, rawNonce: rawNonce, fullName: nil))
        }
        // No listener or push may touch the data being deleted.
        stopSession()
        do {
            try await remote.deleteAccountData(uid: uid)
            if case .apple(_, _, let code?) = proof {
                try await Auth.auth().revokeToken(withAuthorizationCode: code)
            }
            try await user.delete()
        } catch {
            attachPublic()
            await startPrivateSync(uid: uid)
            throw error
        }
        isResetting = true
        defer { isResetting = false }
        beforeWipe()
        try? wipeAccountData()
        account = .guest
        status = .idle
        failures = 0
        attachPublic()
    }

    /// Join any upload in flight and allow one retry within the sign-out deadline.
    private func finalPush(until deadline: ContinuousClock.Instant) async -> Bool {
        let session = self.session
        // Not a task group: a group would wait for the push even after the deadline.
        final class Once { var done = false }
        let once = Once()
        return await withCheckedContinuation { continuation in
            let finish = { (success: Bool) in
                guard !once.done else { return }
                once.done = true
                continuation.resume(returning: success)
            }
            let timer = Task {
                do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
                finish(false)
            }
            Task {
                defer { timer.cancel() }
                guard session == self.session else { return finish(false) }
                if await pushNow() { return finish(true) }
                guard !once.done, session == self.session, isOnline else { return finish(false) }
                try? await Task.sleep(for: .seconds(1))
                guard !once.done, session == self.session else { return finish(false) }
                finish(await pushNow())
            }
        }
    }

    private func stopSession() {
        session += 1
        scheduledPush?.task.cancel()
        scheduledPush = nil
        activePush?.cancel()
        activePush = nil
        pullTask?.cancel()
        publicTask?.cancel()
        privateListeners.forEach { $0.remove() }
        privateListeners = []
        itemListeners.values.forEach { $0.remove() }
        itemListeners = [:]
        publicListener?.remove()
        publicListener = nil
        remoteState = RemoteState()
        listings = []
    }

    /// Deletes the local profile and everything it owns: originals, added copies, progress and pins.
    /// Other creators' cached public adventures stay for guest browsing.
    func wipeAccountData() throws {
        let context = container.mainContext
        let locals = try context.fetch(FetchDescriptor<User>(predicate: #Predicate { $0.isLocal }))
        for user in locals {
            for adventure in user.allMyAdventures { context.delete(adventure) }
        }
        try context.save()
        for user in locals { context.delete(user) }
        try context.save()
        User.ensureLocal(in: context)
        try context.save()
    }

    // MARK: - Push

    private func didSaveChanges() {
        saveGeneration += 1
        if activePush == nil { schedulePush() }
    }

    func schedulePush(after delay: Duration = .seconds(2)) {
        guard !isResetting else { return }
        guard uid != nil else {
            Task { try? await replica.purge() }
            return
        }
        // Keep the earliest deadline so continuous editing can't postpone sync indefinitely.
        let deadline = ContinuousClock.now + delay
        if let scheduledPush, scheduledPush.deadline <= deadline { return }
        scheduledPush?.task.cancel()
        let task = Task {
            do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
            guard !Task.isCancelled else { return }
            scheduledPush = nil
            await pushNow()
        }
        scheduledPush = (deadline, task)
    }

    /// Concurrent callers share the same upload, including edits made while it runs.
    /// - Returns: `true` when the outbox is empty afterwards.
    @discardableResult
    func pushNow() async -> Bool {
        guard let uid else { return false }
        guard isOnline else {
            status = .waitingToSync
            return false
        }
        scheduledPush?.task.cancel()
        scheduledPush = nil
        if let activePush { return await activePush.value }
        let session = self.session
        let task = Task {
            defer { if session == self.session { activePush = nil } }
            return await drainOutbox(uid: uid, session: session)
        }
        activePush = task
        return await task.value
    }

    private func drainOutbox(uid: String, session: Int) async -> Bool {
        guard session == self.session else { return false }
        status = .syncing
        do {
            while session == self.session {
                let generation = saveGeneration
                let box = await replica.outbox()
                guard session == self.session else { return false }
                if box.isEmpty {
                    if generation != saveGeneration { continue }
                    failures = 0
                    status = .idle
                    return true
                }
                guard isOnline else {
                    status = .waitingToSync
                    return false
                }
                try await pushOnce(box, uid: uid, session: session)
                // Acknowledgements skip records edited during upload. Read their latest
                // mutations immediately, even if the next save timer hasn't fired yet.
            }
            return false
        } catch {
            guard session == self.session else { return false }
            failures += 1
            status = isOnline ? .error(error.userMessage) : .waitingToSync
            // Exponential backoff: 2, 4, 8 … seconds, capped at five minutes.
            schedulePush(after: .seconds(min(300, 1 << min(failures, 9))))
            return false
        }
    }

    private func pushOnce(_ box: Outbox, uid: String, session: Int) async throws {
        var acks = [Ack]()
        var merged = false
        var firstError: Error?
        let rows = box.records + box.progress
        // A few writes in flight at once. Each one is its own transaction.
        for chunk in stride(from: 0, to: rows.count, by: 8).map({ Array(rows[$0..<min($0 + 8, rows.count)]) }) {
            guard session == self.session else { return }
            await withTaskGroup(of: Result<(Ack, Bool), Error>.self) { group in
                for row in chunk {
                    group.addTask { [remote] in
                        do {
                            let result = try await remote.push(row, uid: uid)
                            return .success((Ack(kind: row.kind, id: row.id, mutation: row.mutation,
                                                 base: result.written.encodedBase), result.merged))
                        } catch {
                            return .failure(error)
                        }
                    }
                }
                for await result in group {
                    switch result {
                    case .success(let (ack, didMerge)):
                        acks.append(ack)
                        merged = merged || didMerge
                    case .failure(let error): firstError = firstError ?? error
                    }
                }
            }
        }
        guard session == self.session else { return }
        try await replica.acknowledge(acks)
        guard session == self.session else { return }
        // A merged write carries the other device's fields. Now that the records are clean,
        // the cached listener state applies them.
        if merged { schedulePull() }

        for release in box.releases {
            guard session == self.session else { return }
            do {
                if release.snapshot.isEmpty {
                    try await remote.unpublish(adventure: release.adventure, uid: uid)
                    guard session == self.session else { return }
                    try await replica.released(release, version: nil)
                } else {
                    let decoded = try PropertyListDecoder().decode(Release.self, from: release.snapshot)
                    try await remote.publish(decoded, adventure: release.adventure, uid: uid,
                                             nickname: box.nickname)
                    guard session == self.session else { return }
                    try await replica.released(release, version: decoded.version)
                }
            } catch {
                firstError = firstError ?? error
            }
        }
        guard session == self.session else { return }
        try await replica.purge()
        refreshMainContext()
        if let firstError { throw firstError }
    }

    // MARK: - Pull

    /// Background saves don't update models the main context already holds. A refetch does,
    /// and keeps unsaved edits. Call after every `Replica` write so views see sync results.
    private func refreshMainContext() {
        let context = container.mainContext
        _ = try? context.fetch(FetchDescriptor<User>())
        _ = try? context.fetch(FetchDescriptor<Adventure>())
        _ = try? context.fetch(FetchDescriptor<Route>())
        _ = try? context.fetch(FetchDescriptor<Waypoint>())
        _ = try? context.fetch(FetchDescriptor<Clue>())
        _ = try? context.fetch(FetchDescriptor<PointLeg>())
    }

    private func attachPrivate(uid: String) {
        let session = self.session
        privateListeners.append(remote.profile(uid).addSnapshotListener { [weak self] snapshot, _ in
            guard let self, session == self.session, let snapshot, !snapshot.metadata.isFromCache else { return }
            remoteState.profile = snapshot.data().flatMap { try? RecordDTO(document: $0, root: nil) }
            schedulePull()
        })
        privateListeners.append(remote.adventures(uid).addSnapshotListener { [weak self] snapshot, _ in
            guard let self, session == self.session, let snapshot, !snapshot.metadata.isFromCache else { return }
            for doc in snapshot.documents {
                guard let row = try? RecordDTO(document: doc.data(), root: UUID(uuidString: doc.documentID)) else { continue }
                remoteState.roots[row.id] = row
                if itemListeners[row.id] == nil, !row.deleted {
                    attachItems(uid: uid, adventure: row.id, session: session)
                }
            }
            schedulePull()
        })
        privateListeners.append(remote.progress(uid).addSnapshotListener { [weak self] snapshot, _ in
            guard let self, session == self.session, let snapshot, !snapshot.metadata.isFromCache else { return }
            for doc in snapshot.documents {
                if let row = try? RecordDTO(document: doc.data(), root: UUID(uuidString: doc.documentID)) {
                    remoteState.progress[row.id] = row
                }
            }
            schedulePull()
        })
    }

    private func attachItems(uid: String, adventure: UUID, session: Int) {
        itemListeners[adventure] = remote.items(uid, adventure: adventure).addSnapshotListener { [weak self] snapshot, _ in
            guard let self, session == self.session, let snapshot, !snapshot.metadata.isFromCache else { return }
            remoteState.items[adventure] = snapshot.documents.compactMap { try? RecordDTO(document: $0.data(), root: adventure) }
            schedulePull()
        }
    }

    private func withImage(_ profile: RecordDTO?, ids: Set<UUID>) async throws -> RecordDTO? {
        guard let profile else { return nil }
        return try await remote.attachImages([profile], ids: ids).first
    }

    /// Coalesces listener bursts into one background apply.
    private func schedulePull() {
        pullTask?.cancel()
        let session = self.session
        pullTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, session == self.session, let uid else { return }
            let state = remoteState
            let groups = state.roots.values.map { root in
                [root] + (state.items[root.id] ?? []) + [state.progress[root.id]].compactMap { $0 }
            }
            do {
                let stale = await replica.staleIDs(profile: state.profile, adventures: groups, uid: uid)
                let profile = try await withImage(state.profile, ids: stale)
                var withImages = [[RecordDTO]]()
                for group in groups { withImages.append(try await remote.attachImages(group, ids: stale)) }
                guard session == self.session else { return }
                let reordered = try await replica.apply(uid: uid, profile: profile, adventures: withImages, attaching: false)
                guard session == self.session else { return }
                refreshMainContext()
                // Background saves don't trigger the main context's didSave observer.
                if reordered { didSaveChanges() }
            } catch {
                // The next snapshot retries. Offline is never shown as a blocking error.
            }
        }
    }

    /// Listens to the public collection. Guests need no account for this.
    private func attachPublic() {
        guard publicListener == nil else { return }
        let session = self.session
        publicListener = remote.listings.addSnapshotListener { [weak self] snapshot, _ in
            guard let self, session == self.session, let snapshot, !snapshot.metadata.isFromCache else { return }
            listings = snapshot.documents.compactMap(Listing.init)
            refreshPublicCache()
        }
    }

    private func refreshPublicCache() {
        publicTask?.cancel()
        let session = self.session
        let listings = self.listings
        let uid = self.uid
        publicTask = Task {
            guard let needed = try? await replica.updateIndex(listings, uid: uid) else { return }
            refreshMainContext()
            defer { refreshMainContext() }
            for listing in needed {
                guard !Task.isCancelled, session == self.session else { return }
                // A failed download stays uncached and is retried with the next snapshot.
                guard let release = try? await remote.fetchRelease(listing) else { continue }
                try? await replica.cache(listing, rows: release.rows, avatar: release.avatar)
            }
        }
    }
}
