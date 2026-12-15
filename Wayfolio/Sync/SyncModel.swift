import Foundation
import SwiftData

nonisolated enum SyncState: String, Codable { case dirty, synced, deleted }

nonisolated protocol SyncModel: PersistentModel {
    var id: UUID { get set }
    var updatedAt: Date { get set }
    var remoteVersion: Int64? { get set }
    var deletedAt: Date? { get set }
    var syncState: SyncState { get set }
    var mutationID: UUID { get set }
    var fingerprint: String? { get set }
    var syncBase: Data? { get set }
}

extension SyncModel {
    nonisolated func tombstone() {
        guard deletedAt == nil else { return }
        if let a = self as? Adventure {
            guard a.owner.isLocal else { return }
            a.owner.pinnedAdventureIDs.removeAll { $0 == a.id }
            a.publication = a.isCopy ? nil : Data()
            a.routes.forEach { $0.tombstone() }
        } else if let r = self as? Route {
            r.pointLegs.forEach { $0.tombstone() }
            r.waypoints.forEach { $0.tombstone() }
        } else if let w = self as? Waypoint {
            w.clues.forEach { $0.tombstone() }
        }
        deletedAt = .now
        syncState = .deleted
        mutationID = UUID()
    }
}

extension Adventure {
    nonisolated var records: [any SyncModel] {
        var result: [any SyncModel] = [self]
        for route in allRoutes {
            result.append(route)
            for point in route.allWaypoints {
                result.append(point)
                result.append(contentsOf: point.allClues)
            }
            result.append(contentsOf: route.allPointLegs)
        }
        return result
    }
}

nonisolated enum SyncFailure: LocalizedError {
    case invalid, offline, unavailable, verification, stale
    var errorDescription: String? {
        switch self {
        case .invalid: "Couldn’t read this adventure. Try again later."
        case .offline: "Connect to the internet to continue."
        case .unavailable: "Please sign in again to sync this account."
        case .verification: "Check your email to finish signing in. Your work stays on this device until then."
        case .stale: "The account changed. Please try again."
        }
    }
}
