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
        /// The local data is still available, but private sync needs the same account again.
        case needsSignIn(uid: String)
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
    private(set) var isChangingAccount = false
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
    @ObservationIgnored private var syncSuspended = false
    @ObservationIgnored private var guestPurge: Task<Void, Never>?
    @ObservationIgnored private var forcedOffline = false
    @ObservationIgnored private var isExchangingCredentials = false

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
        guard observers.isEmpty else { return }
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
        if !isChangingAccount, let uid, Auth.auth().currentUser?.uid != uid {
            requireSignIn(uid: uid)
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
        guard !isChangingAccount, !isExchangingCredentials, account == .guest else { return }
        let authUser = Auth.auth().currentUser
        let localUID = User.ensureLocal(in: container.mainContext).uid
        guard let user = authUser, localUID == nil || localUID == user.uid else {
            if let localUID { requireSignIn(uid: localUID) } else { account = .guest }
            return
        }
        guard isVerified(user) else {
            if let localUID {
                requireSignIn(uid: localUID)
            } else {
                account = .unverified(email: user.email ?? "")
            }
            return
        }

        isChangingAccount = true
        defer { isChangingAccount = false }
        do {
            if localUID == user.uid {
                try await completeActivation(user)
            } else {
                guard isOnline else { throw SyncFailure.offline }
                let snapshot = try await withAccountRequestTimeout { try await self.fetchActivation(uid: user.uid) }
                try await attachAccount(uid: user.uid, snapshot: snapshot)
            }
        } catch {
            if account == .guest { try? Auth.auth().signOut() }
            status = .error(error.userMessage)
        }
    }

    private func requireSignIn(uid: String) {
        stopSession()
        account = .needsSignIn(uid: uid)
        status = .error(SyncFailure.unavailable.userMessage)
        attachPublic()
    }

    // MARK: - Auth

    private func beginAccountOperation(requiresNetwork: Bool = true) throws {
        guard !isChangingAccount else { throw SyncFailure.accountBusy }
        guard !isExchangingCredentials else { throw SyncFailure.accountTimeout }
        if requiresNetwork, !isOnline { throw SyncFailure.offline }
        isChangingAccount = true
    }

    /// Firebase can still update its cached user after the app stops waiting.
    /// Keep credential exchanges serialized until that SDK call actually returns.
    private func exchangeCredentials(_ exchange: @MainActor () async throws -> AuthDataResult) async throws -> String {
        try Task.checkCancellation()
        isExchangingCredentials = true
        defer { isExchangingCredentials = false }
        let user = try await exchange().user
        if Task.isCancelled {
            if Auth.auth().currentUser?.uid == user.uid { try? Auth.auth().signOut() }
            throw CancellationError()
        }
        return user.uid
    }

    func register(email: String, password: String) async throws {
        guard account == .guest, User.ensureLocal(in: container.mainContext).uid == nil else {
            throw SyncFailure.stale
        }
        try beginAccountOperation()
        defer { isChangingAccount = false }
        do {
            let address = try await withAccountRequestTimeout {
                let uid = try await self.exchangeCredentials {
                    try await Auth.auth().createUser(withEmail: email, password: password)
                }
                guard let user = Auth.auth().currentUser, user.uid == uid else { throw SyncFailure.stale }
                try Task.checkCancellation()
                try await user.sendEmailVerification()
                return user.email ?? email
            }
            account = .unverified(email: address)
        } catch {
            if !isExchangingCredentials { try? Auth.auth().signOut() }
            throw error
        }
    }

    func signIn(email: String, password: String) async throws {
        try await signIn {
            try await Auth.auth().signIn(withEmail: email, password: password)
        }
    }

    func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws {
        let credential = OAuthProvider.appleCredential(withIDToken: idToken, rawNonce: rawNonce, fullName: fullName)
        let suggestedName = fullName.map { PersonNameComponentsFormatter.localizedString(from: $0, style: .default) }
        try await signIn(suggestedName: suggestedName) {
            try await Auth.auth().signIn(with: credential)
        }
    }

    private func signIn(suggestedName: String? = nil,
                        exchange: @escaping @MainActor () async throws -> AuthDataResult) async throws {
        guard uid == nil else { throw SyncFailure.stale }
        try beginAccountOperation()
        defer { isChangingAccount = false }
        do {
            let (uid, snapshot) = try await withAccountRequestTimeout {
                let uid = try await self.exchangeCredentials(exchange)
                return (uid, try await self.fetchActivation(uid: uid))
            }
            try await attachAccount(uid: uid, snapshot: snapshot, suggestedName: suggestedName)
        } catch SyncFailure.verification {
            account = .unverified(email: Auth.auth().currentUser?.email ?? "")
            throw SyncFailure.verification
        } catch {
            if !isExchangingCredentials { try? Auth.auth().signOut() }
            if case SyncFailure.differentAccount = error, let localUID = User.ensureLocal(in: container.mainContext).uid {
                requireSignIn(uid: localUID)
            }
            throw error
        }
    }

    /// Reloads the Firebase user after email verification, then loads the account data.
    func checkVerification() async throws {
        guard case .unverified = account else { return }
        try beginAccountOperation()
        defer { isChangingAccount = false }
        guard let user = Auth.auth().currentUser else {
            account = .guest
            throw SyncFailure.unavailable
        }
        let uid = user.uid
        let snapshot = try await withAccountRequestTimeout {
            try await user.reload()
            return try await self.fetchActivation(uid: uid)
        }
        try await attachAccount(uid: uid, snapshot: snapshot)
    }

    func resendVerification() async throws {
        guard case .unverified = account else { throw SyncFailure.stale }
        try beginAccountOperation()
        defer { isChangingAccount = false }
        guard let user = Auth.auth().currentUser else {
            account = .guest
            throw SyncFailure.unavailable
        }
        try await withAccountRequestTimeout { try await user.sendEmailVerification() }
    }

    /// Leaves an account that has no local data attached yet.
    func cancelVerification() throws {
        guard uid == nil else { throw SyncFailure.stale }
        try beginAccountOperation(requiresNetwork: false)
        defer { isChangingAccount = false }
        try Auth.auth().signOut()
        if case .needsSignIn = account { return }
        account = .guest
        status = .idle
    }

    private func isVerified(_ user: FirebaseAuth.User) -> Bool {
        user.isEmailVerified || user.providerData.contains { $0.providerID == "apple.com" }
    }

    /// Fetches account data before making any local session changes.
    private func fetchActivation(uid: String) async throws -> AccountSnapshot {
        try Task.checkCancellation()
        guard let user = Auth.auth().currentUser, user.uid == uid else { throw SyncFailure.stale }
        if let localUID = User.ensureLocal(in: container.mainContext).uid, localUID != uid || !isVerified(user) {
            throw SyncFailure.differentAccount
        }
        guard isVerified(user) else { throw SyncFailure.verification }

        // Refresh so the token carries `email_verified`, which the rules require.
        _ = try await user.getIDTokenResult(forcingRefresh: true)
        try Task.checkCancellation()
        let snapshot = try await remote.fetchAccount(uid: uid)
        try Task.checkCancellation()
        let stale = await replica.staleIDs(profile: snapshot.profile, adventures: snapshot.adventures, uid: uid)
        let profile = try await withImage(snapshot.profile, ids: stale)
        var groups = [[RecordDTO]]()
        for group in snapshot.adventures {
            try Task.checkCancellation()
            groups.append(try await remote.attachImages(group, ids: stale))
        }
        return AccountSnapshot(profile: profile, adventures: groups)
    }

    /// Commits the account only when the network request completed within the deadline.
    private func attachAccount(uid: String, snapshot: AccountSnapshot, suggestedName: String? = nil) async throws {
        guard let user = Auth.auth().currentUser, user.uid == uid else { throw SyncFailure.stale }
        // Stop guest cache updates before attaching the account's own adventures.
        syncSuspended = true
        stopSession()
        defer {
            syncSuspended = false
            attachPublic()
        }
        try await replica.apply(uid: uid, profile: snapshot.profile, adventures: snapshot.adventures, attaching: true)
        refreshMainContext()
        try await completeActivation(user, suggestedName: suggestedName)
    }

    private func completeActivation(_ user: FirebaseAuth.User, suggestedName: String? = nil) async throws {
        guard Auth.auth().currentUser?.uid == user.uid else {
            requireSignIn(uid: user.uid)
            throw SyncFailure.unavailable
        }
        account = .signedIn(uid: user.uid, email: user.email)
        status = .idle
        let local = User.ensureLocal(in: container.mainContext)
        if let suggestedName, !suggestedName.isEmpty, local.nickname == String(appLocalized: "Guest") {
            local.nickname = suggestedName
            try? container.mainContext.save()
        }
        try? await replica.rescan()
        let session = self.session
        Task {
            guard session == self.session else { return }
            await startPrivateSync(uid: user.uid)
        }
    }

    /// Pushes pending work, then listens. Listening first would race the first writes:
    /// a listener that reads a document as missing while it is being committed can keep
    /// that stale view (seen with the emulator's transaction timestamps).
    private func startPrivateSync(uid: String) async {
        let session = self.session
        await pushNow()
        guard session == self.session, self.uid == uid, Auth.auth().currentUser?.uid == uid,
              privateListeners.isEmpty else { return }
        attachPrivate(uid: uid)
    }

    // MARK: - Sign-out

    /// Signs out and returns the device to a fresh guest.
    ///
    /// Unsynced work gets one final push. If that fails, nothing is discarded until the
    /// caller confirms. The wipe deletes local records only and never sends deletions.
    func signOut(discardingUnsyncedChanges: Bool = false, beforeWipe: () -> Void = {}) async throws -> SignOutResult {
        try beginAccountOperation(requiresNetwork: false)
        defer { isChangingAccount = false }
        let localUID = User.ensureLocal(in: container.mainContext).uid
        if localUID != nil, !discardingUnsyncedChanges {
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
        // This only clears the local Firebase credential and can succeed offline.
        try Auth.auth().signOut()
        if localUID != nil {
            try await finishSignOut(beforeWipe: beforeWipe)
        } else {
            account = .guest
            status = .idle
        }
        return .signedOut
    }

    private func finishSignOut(beforeWipe: () -> Void) async throws {
        stopSession()
        isResetting = true
        defer {
            isResetting = false
            attachPublic()
        }
        // Let any local save already executing on the replica finish before wiping its data.
        await replica.waitForLocalWrites()
        beforeWipe()
        do {
            try wipeAccountData()
        } catch {
            if let uid = User.ensureLocal(in: container.mainContext).uid {
                account = .needsSignIn(uid: uid)
            }
            status = .error(error.userMessage)
            throw error
        }
        account = .guest
        status = .idle
        failures = 0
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
        guard let uid, let user = Auth.auth().currentUser, user.uid == uid else { return nil }
        return user.providerData.contains { $0.providerID == "apple.com" } ? .apple : .password
    }

    /// Permanently deletes the account: its cloud records, publications, images
    /// and Firebase user, then this device's copy. Needs the network.
    ///
    /// Nothing is deleted unless reauthentication succeeds. If cloud deletion fails part way,
    /// sync resumes and the user can try again. Local data is wiped only after the account is gone.
    func deleteAccount(_ proof: Reauthentication, beforeWipe: () -> Void = {}) async throws {
        guard let uid, let user = Auth.auth().currentUser, user.uid == uid else { throw SyncFailure.unavailable }
        try beginAccountOperation()
        defer { isChangingAccount = false }
        switch proof {
        case .password(let password):
            guard let email = user.email else { throw SyncFailure.unavailable }
            try await user.reauthenticate(with: EmailAuthProvider.credential(withEmail: email, password: password))
        case .apple(let idToken, let rawNonce, _):
            try await user.reauthenticate(with: OAuthProvider.appleCredential(withIDToken: idToken, rawNonce: rawNonce, fullName: nil))
        }
        // No listener or new push may touch the data being deleted.
        syncSuspended = true
        stopSession()
        do {
            try await remote.deleteAccountData(uid: uid)
            if case .apple(_, _, let code?) = proof {
                try await Auth.auth().revokeToken(withAuthorizationCode: code)
            }
            try await user.delete()
        } catch {
            syncSuspended = false
            attachPublic()
            await startPrivateSync(uid: uid)
            throw error
        }
        syncSuspended = false
        try await finishSignOut(beforeWipe: beforeWipe)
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
        pullTask = nil
        publicTask?.cancel()
        publicTask = nil
        guestPurge?.cancel()
        guestPurge = nil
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
            context.delete(user)
        }
        context.insert(User(uid: nil, nickname: String(appLocalized: "Guest")))
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: - Push

    private func didSaveChanges() {
        saveGeneration += 1
        if activePush == nil { schedulePush() }
    }

    func schedulePush(after delay: Duration = .seconds(2)) {
        guard !isResetting, !syncSuspended else { return }
        guard uid != nil else {
            guard account == .guest else { return }
            guestPurge?.cancel()
            guestPurge = Task { try? await replica.purge() }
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
        guard !isResetting, !syncSuspended, let uid else { return false }
        guard Auth.auth().currentUser?.uid == uid else {
            if !isChangingAccount { requireSignIn(uid: uid) }
            return false
        }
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
        guard session == self.session else { return }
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
            guard !Task.isCancelled, session == self.session, let uid,
                  Auth.auth().currentUser?.uid == uid else { return }
            let state = remoteState
            let groups = state.roots.values.map { root in
                [root] + (state.items[root.id] ?? []) + [state.progress[root.id]].compactMap { $0 }
            }
            do {
                let stale = await replica.staleIDs(profile: state.profile, adventures: groups, uid: uid)
                let profile = try await withImage(state.profile, ids: stale)
                var withImages = [[RecordDTO]]()
                for group in groups { withImages.append(try await remote.attachImages(group, ids: stale)) }
                guard !Task.isCancelled, session == self.session, Auth.auth().currentUser?.uid == uid else { return }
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
        guard !isResetting, !syncSuspended, publicListener == nil else { return }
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
            guard !Task.isCancelled, session == self.session,
                  let needed = try? await replica.updateIndex(listings, uid: uid) else { return }
            guard !Task.isCancelled, session == self.session else { return }
            refreshMainContext()
            for listing in needed {
                guard !Task.isCancelled, session == self.session else { return }
                // A failed download stays uncached and is retried with the next snapshot.
                guard let release = try? await remote.fetchRelease(listing) else { continue }
                guard !Task.isCancelled, session == self.session else { return }
                try? await replica.cache(listing, rows: release.rows, avatar: release.avatar)
            }
            if !Task.isCancelled, session == self.session { refreshMainContext() }
        }
    }
}
