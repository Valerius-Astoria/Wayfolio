import Foundation
import CryptoKit
import SwiftData

nonisolated enum RecordKind: String, Codable, CaseIterable, Sendable {
    case profile, adventure, route, waypoint, clue, leg, progress
}

/// Only this projection is encoded into Firestore. Images travel separately.
nonisolated struct Payload: Codable, Sendable {
    var id: UUID
    var parent, source, revision: UUID?
    var nickname, motto, creatorId: String?
    var pinnedAdventureIDs: [UUID]?
    var title, subtitle, intro: String?
    var types: [AdventureType]?
    var advisories: [Advisory]?
    var dayCount: Int?
    var addedAt: Double?
    var day, order: Int?
    var transport: String?
    var name, icon, poi, phone, address, shortAddress, url: String?
    var latitude, longitude, radius: Double?
    var schedule: Schedule?
    var hours: Hours?
    var brief, detail, photoName: String?
    var threshold: Float?
    var location: LocationCondition?
    var question: QuestionCondition?
    var start, end: UUID?
    var distance, travelTime: Double?
    var status: Status?
    var checks: [String: Check]?
    /// SHA-256 of the record's image, so merges can tell which side changed it.
    var imageDigest: String?

    nonisolated struct Check: Codable, Sendable {
        var checked: Bool
        var location = false
        var photo = false
        var question = false
        var response: String?
    }
}

nonisolated struct RecordDTO: Codable, Sendable {
    var kind: RecordKind
    /// The adventure that holds this record. Its Firestore path depends on it.
    var root: UUID?
    var payload: Payload
    var image: Data?
    var id: UUID { payload.id }
    var imagePath: String?
    var version: Int64?
    var mutation = UUID()
    var deleted = false
    /// The payload this device last saw confirmed. See `Payload.merge`.
    var base: Data?

    init(_ model: any SyncModel) {
        var p = Payload(id: model.id)
        switch model {
        case let u as User:
            kind = .profile
            p.nickname = u.nickname
            p.motto = u.motto
            p.intro = u.intro
            p.pinnedAdventureIDs = u.pinnedAdventureIDs
            image = u.avatar
        case let a as Adventure:
            kind = .adventure
            root = a.id
            p.title = a.title
            p.subtitle = a.subtitle
            p.intro = a.intro
            p.types = a.types
            p.advisories = a.advisories
            p.dayCount = a.dayCount
            p.addedAt = a.addedAt.timeIntervalSince1970
            if a.isCopy {
                p.source = a.sourceAdventureId
                p.revision = a.publishedVersion
                p.creatorId = a.creator.uid
                p.nickname = a.creator.nickname
            }
            image = a.cover
        case let r as Route:
            kind = .route
            root = r.adventure.id
            p.parent = r.adventure.id
            p.title = r.title
            p.subtitle = r.subtitle
            p.intro = r.intro
            p.day = r.day
            p.order = r.order
            p.transport = String(describing: r.defaultTransportType)
        case let w as Waypoint:
            kind = .waypoint
            root = w.route.adventure.id
            p.parent = w.route.id
            p.source = w.sourceID
            p.name = w.name
            p.icon = w.icon
            p.intro = w.intro
            p.order = w.order
            p.latitude = w.latitude
            p.longitude = w.longitude
            p.radius = w.checkRadius
            p.poi = w.poiIdentifier
            p.phone = w.phoneNumber
            p.address = w.fullAddress
            p.shortAddress = w.shortAddress
            p.url = w.url?.absoluteString
            p.schedule = w.schedule
            p.hours = w.hours
        case let c as Clue:
            kind = .clue
            root = c.waypoint.route.adventure.id
            p.parent = c.waypoint.id
            p.source = c.sourceID
            p.order = c.order
            p.name = c.name
            p.icon = c.icon
            p.brief = c.brief
            p.detail = c.detail
            p.location = c.location
            p.location?.isChecked = false
            p.question = c.question
            p.question?.isChecked = false
            p.question?.response = nil
            p.photoName = c.photo?.name
            p.threshold = c.photo?.threshold
            image = c.photo?.reference
        case let l as PointLeg:
            kind = .leg
            root = l.route.adventure.id
            p.parent = l.route.id
            p.start = l.startingPoint.id
            p.end = l.endPoint.id
            p.order = l.order
            p.transport = String(describing: l.transportType)
            p.distance = l.distance
            p.travelTime = l.expectedTravelTime
        default: preconditionFailure("Missing sync projection")
        }
        if let image { p.imageDigest = Data(SHA256.hash(data: image)).base64EncodedString() }
        payload = p
        base = model.syncBase
        deleted = model.deletedAt != nil
        version = model.remoteVersion
        mutation = model.mutationID
    }

    init(progress a: Adventure) {
        kind = .progress
        root = a.id
        var p = Payload(id: a.id)
        p.status = a.status
        var checks = [String: Payload.Check]()
        for w in a.orderedWaypoints {
            if w.isChecked || w.location?.isChecked == true {
                checks[(w.sourceID ?? w.id).uuidString] = .init(checked: w.isChecked, location: w.location?.isChecked == true)
            }
            for c in w.clues {
                let check = Payload.Check(checked: c.isChecked, location: c.location?.isChecked == true,
                                          photo: c.photo?.isChecked == true, question: c.question?.isChecked == true,
                                          response: c.question?.response)
                if check.checked || check.location || check.photo || check.question || check.response != nil {
                    checks[(c.sourceID ?? c.id).uuidString] = check
                }
            }
        }
        p.checks = checks
        payload = p
        version = a.progressVersion
        deleted = a.deletedAt != nil
        mutation = a.progressMutation
        base = a.progressBase
    }

    init(kind: RecordKind, payload: Payload) {
        self.kind = kind
        self.payload = payload
    }

    var fingerprint: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        var hash = SHA256()
        if let body = try? encoder.encode(payload) { hash.update(data: body) }
        if let image { hash.update(data: image) }
        hash.update(data: Data([deleted ? 1 : 0]))
        return Data(hash.finalize()).base64EncodedString()
    }
}

// MARK: - Merging

nonisolated extension Payload {
    /// JSON with sorted keys, the format of `syncBase`.
    var encodedBase: Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try? encoder.encode(self)
    }

    /// Three-way merge of a record edited on two devices.
    ///
    /// A field this device changed since `base` keeps the local value. The local write reaches
    /// the server last, so it is the newer one. Every other field takes the remote value.
    /// Check-ins merge per checkpoint, so progress made on either device survives.
    /// Without a base nothing is known about the remote edit, and the local record wins.
    static func merge(local: Payload, remote: Payload, base: Data?) -> Payload {
        guard let base,
              let b = try? JSONSerialization.jsonObject(with: base) as? [String: Any],
              let l = local.encodedBase.flatMap({ try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }),
              let r = remote.encodedBase.flatMap({ try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }),
              let data = try? JSONSerialization.data(withJSONObject: merge(l, r, b, nested: ["checks"])),
              let merged = try? JSONDecoder().decode(Payload.self, from: data) else { return local }
        return merged
    }

    private static func merge(_ l: [String: Any], _ r: [String: Any], _ b: [String: Any],
                              nested: Set<String>) -> [String: Any] {
        var result = l
        for key in Set(l.keys).union(r.keys) {
            if nested.contains(key) {
                let merged = merge(l[key] as? [String: Any] ?? [:], r[key] as? [String: Any] ?? [:],
                                   b[key] as? [String: Any] ?? [:], nested: [])
                result[key] = merged.isEmpty && l[key] == nil && r[key] == nil ? nil : merged
            } else if same(l[key], b[key]) {
                result[key] = r[key]
            }
        }
        return result
    }

    private static func same(_ a: Any?, _ b: Any?) -> Bool {
        switch (a, b) {
        case (nil, nil): true
        case let (a?, b?): (a as AnyObject).isEqual(b)
        default: false
        }
    }
}

/// A durable, immutable local publication request. An empty Data value requests unpublishing.
nonisolated struct Release: Codable, Sendable {
    let version: UUID
    let items: [RecordDTO]
    init(_ adventure: Adventure) {
        version = UUID()
        items = adventure.records.filter { $0.deletedAt == nil }.map(RecordDTO.init)
    }
    func encoded() throws -> Data { try PropertyListEncoder().encode(self) }
}

extension User {
    /// Called synchronously before the UI context saves, including SwiftData autosaves.
    /// Compare content independently from progress so a check-in cannot dirty a route.
    nonisolated func stageChanges(in context: ModelContext) {
        let changes = context.changedModelsArray + context.insertedModelsArray
        var affected = Set<Adventure>()
        for case let item as any SyncModel in changes {
            let adventure: Adventure?
            switch item {
            case let a as Adventure: adventure = a
            case let r as Route: adventure = r.adventure
            case let w as Waypoint: adventure = w.route.adventure
            case let c as Clue: adventure = c.waypoint.route.adventure
            case let l as PointLeg: adventure = l.route.adventure
            default: adventure = nil
            }
            if let adventure {
                guard adventure.owner === self else { continue }
                affected.insert(adventure)
                if adventure.isCopy && item.remoteVersion != nil && item.deletedAt == nil { continue }
            } else if item as? User !== self { continue }
            let digest = RecordDTO(item).fingerprint
            guard item.fingerprint != digest else { continue }
            item.fingerprint = digest
            item.updatedAt = .now
            item.mutationID = UUID()
            item.syncState = item.deletedAt == nil ? .dirty : .deleted
        }
        for a in affected {
            let digest = RecordDTO(progress: a).fingerprint
            if a.progressFingerprint != digest {
                a.progressFingerprint = digest
                a.progressDirty = true
                a.progressMutation = UUID()
            }
        }
    }
}
