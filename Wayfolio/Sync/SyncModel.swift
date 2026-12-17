import AuthenticationServices
import FirebaseAuth
import FirebaseFirestore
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
    case invalid, offline, unavailable, verification, stale, accountBusy, differentAccount, accountTimeout
    var errorDescription: String? {
        switch self {
        case .invalid: String(appLocalized: "Couldn’t load this adventure. Try again later.")
        case .offline: String(appLocalized: "Connect to the internet to continue.")
        case .unavailable: String(appLocalized: "Log in again to keep syncing.")
        case .verification: String(appLocalized: "Email not verified. Open the link we sent, then try again.")
        case .stale: String(appLocalized: "Your account changed. Try again.")
        case .accountBusy: String(appLocalized: "An account action is already in progress. Try again shortly.")
        case .accountTimeout: String(appLocalized: "We can’t connect to the server right now. Please consider switching to a different network.")
        case .differentAccount: String(appLocalized: "Log in with the account already on this device to keep its changes.")
        }
    }
}

extension Error {
    /// A short message for the user. Errors written for the user keep their text;
    /// backend and system errors become a plain explanation instead of their raw description.
    var userMessage: String {
        if self is SyncFailure || self is ConditionFailure || self is LocationError {
            return localizedDescription
        }
        let error = self as NSError
        if error.domain == AuthErrors.domain, let code = AuthErrorCode(rawValue: error.code) {
            switch code {
            case .networkError:
                return Self.connectionMessage
            case .invalidEmail:
                return String(appLocalized: "Enter a valid email address.")
            case .wrongPassword, .invalidCredential, .userNotFound, .userMismatch:
                return String(appLocalized: "The email or password is incorrect.")
            case .emailAlreadyInUse:
                return String(appLocalized: "This email is already registered. Log in instead.")
            case .weakPassword:
                return String(appLocalized: "Use a password with at least 6 characters.")
            case .tooManyRequests:
                return String(appLocalized: "Too many attempts. Try again later.")
            case .userDisabled:
                return String(appLocalized: "This account has been disabled.")
            case .requiresRecentLogin:
                return String(appLocalized: "For security, please log in again.")
            case .accountExistsWithDifferentCredential, .credentialAlreadyInUse:
                return String(appLocalized: "This email uses a different sign-in method.")
            default:
                break
            }
        }
        if error.domain == NSURLErrorDomain
            || (error.domain == FirestoreErrorDomain
                && [FirestoreErrorCode.unavailable.rawValue, FirestoreErrorCode.deadlineExceeded.rawValue].contains(error.code)) {
            return Self.connectionMessage
        }
        if error.domain == ASAuthorizationError.errorDomain {
            return String(appLocalized: "Couldn’t sign in with Apple. Try again.")
        }
        return String(appLocalized: "Something went wrong. Try again.")
    }

    private static var connectionMessage: String {
        SyncFailure.accountTimeout.localizedDescription
    }
}
