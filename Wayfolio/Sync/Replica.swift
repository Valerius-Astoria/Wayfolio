import Foundation
import SwiftData

nonisolated struct Listing: Sendable {
    let id: UUID
    let version: UUID
    let creator: String
    let nickname: String
    let count: Int
}

/// A fresh context per batch sees local saves made while a listener was downloading.
actor Replica {
    let container: ModelContainer
    init(_ container: ModelContainer) { self.container = container }

    private func context() -> ModelContext {
        let db = ModelContext(container)
        db.autosaveEnabled = false
        return db
    }

    private func author(_ uid: String, in db: ModelContext) throws -> User {
        if let found = try db.fetch(FetchDescriptor<User>()).first(where: { !$0.isLocal && $0.uid == uid }) {
            return found
        }
        let u = User(uid: uid, nickname: "")
        u.isLocal = false
        u.syncState = .synced
        db.insert(u)
        return u
    }

    func updateIndex(_ listings: [Listing], uid: String?) throws -> [Listing] {
        try Task.checkCancellation()
        let db = context()
        let local = User.ensureLocal(in: db)
        let all = try db.fetch(FetchDescriptor<Adventure>())
        for a in all where !a.isCopy {
            let live = listings.first { $0.id == a.id && $0.creator == a.creator.uid }
            if a.owner.isLocal {
                guard uid != nil, uid == local.uid else { continue }
                if a.publishedVersion != live?.version {
                    a.publishedVersion = live?.version
                    a.isPublished = live != nil
                }
            } else if live == nil || a.creator.uid == uid {
                db.delete(a)
            }
        }
        try Task.checkCancellation()
        try db.save()
        return listings.filter { item in
            item.creator != uid && !all.contains { !$0.owner.isLocal && $0.id == item.id && $0.publishedVersion == item.version }
        }
    }

    func cache(_ listing: Listing, rows: [RecordDTO], avatar: Data?) throws {
        try Task.checkCancellation()
        let db = context()
        guard rows.count == listing.count, let root = rows.first(where: { $0.kind == .adventure }),
              root.id == listing.id, root.image != nil, root.payload.source == nil else { throw SyncFailure.invalid }
        let owner = try author(listing.creator, in: db)
        owner.nickname = listing.nickname
        owner.avatar = avatar
        let old = owner.myAdventures.first { $0.id == listing.id }
        let a = try graph(rows, existing: nil, owner: owner, creator: owner, db: db)
        a.isPublished = true
        a.publishedVersion = listing.version
        if let old { db.delete(old) }
        try Task.checkCancellation()
        try db.save()
    }

    /// Returns whether reconciling remote order created local edits to send back.
    @discardableResult
    func apply(uid: String, profile: RecordDTO?, adventures: [[RecordDTO]], attaching: Bool) throws -> Bool {
        try Task.checkCancellation()
        let db = context()
        var reordered = false
        let u = User.ensureLocal(in: db)
        guard u.uid == uid || (attaching && u.uid == nil) else { throw SyncFailure.stale }
        let guest = u.uid == nil
        u.uid = uid
        let pins = guest ? u.pinnedAdventureIDs : []
        if let profile, guest || shouldApply(profile, to: u) {
            let p = profile.payload
            u.nickname = p.nickname ?? ""
            u.intro = p.intro
            u.motto = p.motto
            u.avatar = profile.image
            u.pinnedAdventureIDs = p.pinnedAdventureIDs ?? []
            accept(profile, on: u)
        }
        if guest {
            for pin in pins where !u.pinnedAdventureIDs.contains(pin) { u.pinnedAdventureIDs.append(pin) }
            for a in try db.fetch(FetchDescriptor<Adventure>()) where !a.owner.isLocal && a.owner.uid == uid {
                db.delete(a)
            }
        }
        for rows in adventures {
            guard let root = rows.first(where: { $0.kind == .adventure }) else { continue }
            let old = u.allMyAdventures.first { $0.id == root.id }
            if root.deleted {
                if let old, shouldApply(root, to: old) { db.delete(old) }
                continue
            }
            let p = root.payload
            var creator = u
            if let source = p.source, let version = p.revision, let original = p.creatorId {
                creator = try author(original, in: db)
                if creator.nickname.isEmpty { creator.nickname = p.nickname ?? "" }
                if guest, let duplicate = u.myAdventures.first(where: {
                    $0.sourceAdventureId == source && $0.publishedVersion == version && $0.id != root.id
                }) {
                    let merged = try graph(rows, existing: old, owner: u, creator: creator, db: db)
                    merged.applyProgress(RecordDTO(progress: duplicate).payload, merging: true)
                    merged.progressDirty = true
                    merged.progressMutation = UUID()
                    merged.progressFingerprint = RecordDTO(progress: merged).fingerprint
                    if u.pinnedAdventureIDs.contains(duplicate.id) {
                        u.pinnedAdventureIDs.removeAll { $0 == duplicate.id }
                        if !u.pinnedAdventureIDs.contains(merged.id) { u.pinnedAdventureIDs.append(merged.id) }
                    }
                    db.delete(duplicate)
                    continue
                }
            }
            let adventure = try graph(rows, existing: old, owner: u, creator: creator, db: db)
            if !adventure.isCopy, renumber(adventure) { reordered = true }
        }
        if guest {
            if profile == nil || u.pinnedAdventureIDs != profile?.payload.pinnedAdventureIDs {
                u.syncState = .dirty
                u.mutationID = UUID()
                u.fingerprint = RecordDTO(u).fingerprint
            }
        }
        try Task.checkCancellation()
        try db.save()
        return reordered
    }

    /// Remote rows overwrite only clean records with an older server version.
    /// A row carrying this device's own mutation is the echo of a push. It only records the version.
    private func shouldApply(_ row: RecordDTO, to model: any SyncModel) -> Bool {
        if row.mutation == model.mutationID {
            if let version = row.version, version > (model.remoteVersion ?? -1) { model.remoteVersion = version }
            return false
        }
        return model.syncState == .synced && (row.version ?? 0) > (model.remoteVersion ?? -1)
    }

    private func accept(_ row: RecordDTO, on model: any SyncModel) {
        model.id = row.id
        model.syncState = .synced
        model.remoteVersion = row.version
        model.mutationID = row.mutation
        if let version = row.version { model.updatedAt = Date(timeIntervalSince1970: Double(version) / 1_000_000) }
        model.fingerprint = RecordDTO(model).fingerprint
        model.syncBase = row.payload.encodedBase
    }

    private func graph(_ rows: [RecordDTO], existing: Adventure?, owner: User, creator: User,
                       db: ModelContext) throws -> Adventure {
        guard let root = rows.first(where: { $0.kind == .adventure }) else { throw SyncFailure.invalid }
        let h = root.payload
        let a = existing ?? Adventure(title: "", subtitle: nil, intro: "", owner: owner, creator: creator)
        if existing == nil { db.insert(a) }
        if existing == nil || shouldApply(root, to: a) {
            a.title = h.title ?? ""
            a.subtitle = h.subtitle
            a.intro = h.intro ?? ""
            a.dayCount = h.dayCount ?? 1
            a.advisories = h.advisories ?? []
            a.types = h.types ?? []
            a.cover = root.image
            a.addedAt = Date(timeIntervalSince1970: h.addedAt ?? 0)
            a.sourceAdventureId = h.source
            if h.source != nil { a.publishedVersion = h.revision }
            accept(root, on: a)
        }
        let initial = a.records
        var models = Dictionary(initial.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for kind in [RecordKind.route, .waypoint, .clue, .leg] {
            for row in rows where row.kind == kind {
                let p = row.payload
                let prior = models[p.id]
                if let prior, !shouldApply(row, to: prior) { continue }
                if row.deleted {
                    if let prior { db.delete(prior) }
                    models[p.id] = nil
                    continue
                }
                guard let parent = p.parent, let container = models[parent] else {
                    if owner.isLocal { continue }
                    throw SyncFailure.invalid
                }
                let model: any SyncModel
                let mode = TransportType.allCases.first { String(describing: $0) == p.transport } ?? .walking
                switch kind {
                case .route:
                    guard parent == a.id else { throw SyncFailure.invalid }
                    let r = prior as? Route ?? Route(name: "", brief: nil, intro: nil, on: 1, in: a)
                    r.title = p.title ?? ""
                    r.intro = p.intro
                    r.subtitle = p.subtitle
                    r.day = p.day ?? 1
                    r.order = p.order ?? 0
                    r.defaultTransportType = mode
                    model = r
                case .waypoint:
                    guard let r = container as? Route, let schedule = p.schedule else { throw SyncFailure.invalid }
                    let w = prior as? Waypoint ?? Waypoint(name: "", schedule: schedule, latitude: 0, longitude: 0, order: 0, route: r)
                    w.sourceID = p.source
                    w.order = p.order ?? 0
                    w.name = p.name ?? ""
                    w.icon = p.icon ?? "mappin"
                    w.intro = p.intro
                    w.latitude = p.latitude ?? 0
                    w.longitude = p.longitude ?? 0
                    w.checkRadius = p.radius ?? 100
                    w.poiIdentifier = p.poi
                    w.phoneNumber = p.phone
                    w.fullAddress = p.address
                    w.shortAddress = p.shortAddress
                    w.url = p.url.flatMap(URL.init(string:))
                    w.schedule = schedule
                    w.hours = p.hours
                    model = w
                case .clue:
                    guard let w = container as? Waypoint else { throw SyncFailure.invalid }
                    let c = prior as? Clue ?? Clue(clueName: "", detail: "", waypoint: w, order: 0)
                    let checked = (c.location?.isChecked, c.photo?.isChecked, c.question?.isChecked, c.question?.response)
                    c.order = p.order ?? 0
                    c.sourceID = p.source
                    c.name = p.name ?? ""
                    c.icon = p.icon ?? "folder"
                    c.brief = p.brief
                    c.detail = p.detail ?? ""
                    c.location = p.location
                    c.location?.isChecked = checked.0 ?? false
                    c.question = p.question
                    c.question?.isChecked = checked.2 ?? false
                    c.question?.response = checked.3
                    c.photo = row.image.map { PhotoCondition(name: p.photoName ?? "", data: $0, threshold: p.threshold ?? 0.5) }
                    c.photo?.isChecked = checked.1 ?? false
                    model = c
                case .leg:
                    guard let r = container as? Route, let start = p.start, let end = p.end,
                          let from = models[start] as? Waypoint, let to = models[end] as? Waypoint,
                          from.route === r, to.route === r else {
                        if owner.isLocal { continue }
                        throw SyncFailure.invalid
                    }
                    let l = prior as? PointLeg ?? PointLeg(startingPoint: from, endPoint: to, transportType: mode, order: 0, route: r)
                    l.order = p.order ?? 0
                    l.startingPoint = from
                    l.endPoint = to
                    l.transportType = mode
                    l.distance = p.distance
                    l.expectedTravelTime = p.travelTime
                    model = l
                default: throw SyncFailure.invalid
                }
                if prior == nil { db.insert(model) }
                accept(row, on: model)
                models[p.id] = model
            }
        }
        let progressRow = rows.first { $0.kind == .progress && !$0.deleted }
        if let progressRow, progressRow.mutation == a.progressMutation {
            a.progressVersion = max(a.progressVersion ?? -1, progressRow.version ?? -1)
        } else if let progress = progressRow,
           existing == nil || (!a.progressDirty && (progress.version ?? 0) > (a.progressVersion ?? -1)) {
            a.applyProgress(progress.payload, merging: false)
            a.progressVersion = progress.version
            a.progressMutation = progress.mutation
            a.progressDirty = false
            a.progressFingerprint = RecordDTO(progress: a).fingerprint
            a.progressBase = progress.payload.encodedBase
        } else if existing == nil {
            a.progressDirty = false
            a.progressFingerprint = RecordDTO(progress: a).fingerprint
        }
        return a
    }

    /// After concurrent reorders both sides may claim the same position. Each record kept
    /// its last server write, so close any gaps or ties and push the new numbers.
    private func renumber(_ a: Adventure) -> Bool {
        var changed = false
        func fix<T: SyncModel>(_ items: [T], order: ReferenceWritableKeyPath<T, Int>) {
            for (index, item) in items.enumerated() where item[keyPath: order] != index {
                changed = true
                item[keyPath: order] = index
                item.syncState = .dirty
                item.mutationID = UUID()
                item.fingerprint = RecordDTO(item).fingerprint
            }
        }
        for day in Set(a.routes.map(\.day)) {
            fix(a.routes.filter { $0.day == day }.sorted { $0.order < $1.order }, order: \.order)
        }
        for r in a.routes {
            fix(r.waypoints.sorted { $0.order < $1.order }, order: \.order)
            for w in r.waypoints { fix(w.clues.sorted { $0.order < $1.order }, order: \.order) }
        }
        return changed
    }
}

extension Adventure {
    nonisolated func applyProgress(_ p: Payload, merging: Bool) {
        let checks = p.checks ?? [:]
        for w in orderedWaypoints {
            let item = checks[(w.sourceID ?? w.id).uuidString]
            w.isChecked = (merging && w.isChecked) || item?.checked == true
            if item?.location == true { w.requireArrival(within: w.checkRadius) }
            if !merging || item?.location == true { w.location?.isChecked = item?.location == true }
            for c in w.clues {
                let state = checks[(c.sourceID ?? c.id).uuidString]
                c.isChecked = (merging && c.isChecked) || state?.checked == true
                if !merging || state?.location == true { c.location?.isChecked = state?.location == true }
                if !merging || state?.photo == true { c.photo?.isChecked = state?.photo == true }
                if !merging || state?.question == true || c.question?.response == nil {
                    c.question?.isChecked = state?.question == true
                    c.question?.response = state?.response
                }
            }
        }
        if !merging || status == .notStarted || p.status == .completed { status = p.status ?? .notStarted }
    }
}

// MARK: - Outbox

/// The pending publication of one adventure. An empty `snapshot` requests unpublishing.
nonisolated struct PendingRelease: Sendable {
    let adventure: UUID
    let snapshot: Data
}

/// Work to push, read in one pass from SwiftData.
nonisolated struct Outbox: Sendable {
    var records: [RecordDTO] = []
    var progress: [RecordDTO] = []
    var releases: [PendingRelease] = []
    var nickname = ""
    var isEmpty: Bool { records.isEmpty && progress.isEmpty && releases.isEmpty }
}

/// A write the server confirmed.
nonisolated struct Ack: Sendable {
    let kind: RecordKind
    let id: UUID
    let mutation: UUID
    /// The payload the server now holds, the base for the next merge.
    let base: Data?
}

extension Replica {
    private func localGraph(_ db: ModelContext) -> (user: User, records: [UUID: any SyncModel]) {
        let u = User.ensureLocal(in: db)
        var records: [UUID: any SyncModel] = [u.id: u]
        for a in u.allMyAdventures {
            for record in a.records { records[record.id] = record }
        }
        return (u, records)
    }

    /// Marks records whose content changed without passing through `stageChanges`.
    func rescan() throws {
        let db = ModelContext(container)
        let (u, records) = localGraph(db)
        for item in records.values {
            if let a = owningAdventure(item), a.isCopy, item.remoteVersion != nil, item.deletedAt == nil { continue }
            let digest = RecordDTO(item).fingerprint
            guard item.fingerprint != digest else { continue }
            item.fingerprint = digest
            item.mutationID = UUID()
            item.syncState = item.deletedAt == nil ? .dirty : .deleted
        }
        for a in u.allMyAdventures where a.progressFingerprint != RecordDTO(progress: a).fingerprint {
            a.progressFingerprint = RecordDTO(progress: a).fingerprint
            a.progressDirty = true
            a.progressMutation = UUID()
        }
        if db.hasChanges { try db.save() }
    }

    private func owningAdventure(_ item: any SyncModel) -> Adventure? {
        switch item {
        case let a as Adventure: a
        case let r as Route: r.adventure
        case let w as Waypoint: w.route.adventure
        case let c as Clue: c.waypoint.route.adventure
        case let l as PointLeg: l.route.adventure
        default: nil
        }
    }

    func outbox() -> Outbox {
        let db = ModelContext(container)
        let (u, records) = localGraph(db)
        var box = Outbox(nickname: u.nickname)
        for item in records.values where item.syncState != .synced {
            box.records.append(RecordDTO(item))
        }
        for a in u.allMyAdventures {
            if a.progressDirty && a.deletedAt == nil { box.progress.append(RecordDTO(progress: a)) }
            if let snapshot = a.publication, !a.isCopy { box.releases.append(.init(adventure: a.id, snapshot: snapshot)) }
        }
        return box
    }

    /// Marks confirmed writes synced, unless the record changed again while the write was in flight.
    func acknowledge(_ acks: [Ack]) throws {
        try Task.checkCancellation()
        let db = ModelContext(container)
        let (u, records) = localGraph(db)
        for ack in acks {
            if ack.kind == .progress {
                if let a = u.allMyAdventures.first(where: { $0.id == ack.id }), a.progressMutation == ack.mutation {
                    a.progressDirty = false
                    a.progressBase = ack.base
                }
            } else if let item = records[ack.id], item.mutationID == ack.mutation {
                item.syncState = .synced
                item.syncBase = ack.base
            }
        }
        try Task.checkCancellation()
        if db.hasChanges { try db.save() }
    }

    /// Records that a release request finished. A newer request stays queued.
    func released(_ release: PendingRelease, version: UUID?) throws {
        try Task.checkCancellation()
        let db = ModelContext(container)
        let u = User.ensureLocal(in: db)
        guard let a = u.allMyAdventures.first(where: { $0.id == release.adventure }) else { return }
        if a.publication == release.snapshot { a.publication = nil }
        a.publishedVersion = version
        a.isPublished = version != nil
        try Task.checkCancellation()
        try db.save()
    }

    /// Hard-deletes tombstones once the server has them, children first.
    /// Guests never sync, so their tombstones go immediately.
    func purge() throws {
        try Task.checkCancellation()
        let db = ModelContext(container)
        let (u, records) = localGraph(db)
        let ready = records.values.filter { $0.deletedAt != nil && ($0.syncState == .synced || u.uid == nil) }
        let rank: (any SyncModel) -> Int = {
            switch $0 {
            case is Clue, is PointLeg: 0
            case is Waypoint: 1
            case is Route: 2
            default: 3
            }
        }
        for item in ready.sorted(by: { rank($0) < rank($1) }) where !item.isDeleted {
            if u.uid != nil, let a = item as? Adventure, a.publication != nil { continue }
            db.delete(item)
        }
        try Task.checkCancellation()
        if db.hasChanges { try db.save() }
    }

    /// All local writes are synchronous on this actor. Await this after cancelling
    /// old tasks to ensure no previously started write is still saving.
    func waitForLocalWrites() {}

    /// Unsynced edits, deletions, check-ins or queued publications.
    func hasPendingWork() -> Bool {
        !outbox().isEmpty
    }

    /// Ids of rows that would change local data, so only their images are downloaded.
    func staleIDs(profile: RecordDTO?, adventures: [[RecordDTO]], uid: String) -> Set<UUID> {
        let db = ModelContext(container)
        let (u, records) = localGraph(db)
        var ids = Set<UUID>()
        if let profile, u.uid == nil || profile.mutation != u.mutationID && u.syncState == .synced &&
            (profile.version ?? 0) > (u.remoteVersion ?? -1) {
            ids.insert(profile.id)
        }
        for row in adventures.joined() where row.kind != .progress {
            guard let model = records[row.id] else { ids.insert(row.id); continue }
            if row.mutation != model.mutationID && model.syncState == .synced &&
                (row.version ?? 0) > (model.remoteVersion ?? -1) {
                ids.insert(row.id)
            }
        }
        return ids
    }
}
