import CryptoKit
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import FirebaseStorage
import Foundation
import UIKit

// MARK: - Document mapping

nonisolated extension RecordDTO {
    /// Server timestamps become microseconds so they fit `remoteVersion`.
    static func micros(_ t: Timestamp) -> Int64 {
        t.seconds * 1_000_000 + Int64(t.nanoseconds / 1_000)
    }

    /// The private envelope under `users/{uid}`. Image bytes never enter Firestore.
    func privateDocument(imagePath: String?, username: String) throws -> [String: Any] {
        var doc: [String: Any] = [
            "kind": kind.rawValue,
            "payload": try Firestore.Encoder().encode(payload),
            "deleted": deleted,
            "mutationId": mutation.uuidString,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        if let imagePath { doc["imagePath"] = imagePath }
        if kind == .profile {
            doc["username"] = username
            doc["nickname"] = payload.nickname ?? ""
            doc["pinnedAdventureIDs"] = (payload.pinnedAdventureIDs ?? []).map(\.uuidString)
        }
        return doc
    }

    /// A release item. Player state was already stripped by `RecordDTO.init`.
    func publicDocument(imagePath: String?) throws -> [String: Any] {
        var published = payload
        published.imageDigest = nil
        var doc: [String: Any] = ["kind": kind.rawValue, "payload": try Firestore.Encoder().encode(published)]
        if let imagePath { doc["imagePath"] = imagePath }
        return doc
    }

    init(document data: [String: Any], root: UUID?) throws {
        guard let raw = data["kind"] as? String, let kind = RecordKind(rawValue: raw),
              let map = data["payload"] as? [String: Any] else { throw SyncFailure.invalid }
        self.init(kind: kind, payload: try Firestore.Decoder().decode(Payload.self, from: map))
        self.root = root
        version = (data["updatedAt"] as? Timestamp).map(Self.micros)
        mutation = (data["mutationId"] as? String).flatMap(UUID.init(uuidString:)) ?? UUID()
        deleted = data["deleted"] as? Bool ?? false
        imagePath = data["imagePath"] as? String
    }
}

nonisolated extension Listing {
    init?(_ snapshot: DocumentSnapshot) {
        guard let data = snapshot.data(), let id = UUID(uuidString: snapshot.documentID),
              let version = (data["version"] as? String).flatMap(UUID.init(uuidString:)),
              let creator = data["creatorId"] as? String, let count = data["count"] as? Int else { return nil }
        self.init(id: id, version: version, creator: creator, nickname: data["nickname"] as? String ?? "", count: count)
    }
}

/// Everything the account owns in Firestore, grouped by adventure.
nonisolated struct AccountSnapshot: Sendable {
    var profile: RecordDTO?
    var adventures: [[RecordDTO]]
}

// MARK: - Remote

/// The only type that reads and writes Firestore and Storage. Firebase objects are thread-safe.
nonisolated final class FirebaseRemote: @unchecked Sendable {
    static let maxImageSize: Int64 = 15 * 1024 * 1024

    var db: Firestore { Firestore.firestore() }
    var storage: Storage { Storage.storage() }

    /// Call once at launch, before anything touches Firebase.
    /// Firestore keeps a memory-only cache so SwiftData stays the only local store.
    static func configure(useEmulators: Bool) {
        guard FirebaseApp.app() == nil else { return }
        FirebaseApp.configure()
        let settings = Firestore.firestore().settings
        settings.cacheSettings = MemoryCacheSettings()
        if useEmulators {
            settings.host = "127.0.0.1:8080"
            settings.isSSLEnabled = false
            Auth.auth().useEmulator(withHost: "127.0.0.1", port: 9099)
            Storage.storage().useEmulator(withHost: "127.0.0.1", port: 9199)
        }
        Firestore.firestore().settings = settings
    }

    /// Signs out a session left in the keychain by an earlier run. For UI tests only.
    static func endPersistedSession() {
        try? Auth.auth().signOut()
    }

    // MARK: Paths

    func profile(_ uid: String) -> DocumentReference { db.collection("users").document(uid) }

    func adventures(_ uid: String) -> CollectionReference { profile(uid).collection("adventures") }

    func items(_ uid: String, adventure: UUID) -> CollectionReference {
        adventures(uid).document(adventure.uuidString).collection("items")
    }

    func progress(_ uid: String) -> CollectionReference { profile(uid).collection("progress") }

    var listings: CollectionReference { db.collection("publicAdventures") }

    func release(_ adventure: UUID, creator: String, version: UUID) -> CollectionReference {
        listings.document(adventure.uuidString).collection("authors").document(creator)
            .collection("releases").document(version.uuidString).collection("items")
    }

    private func reference(for row: RecordDTO, uid: String) throws -> DocumentReference {
        switch row.kind {
        case .profile: return profile(uid)
        case .adventure: return adventures(uid).document(row.id.uuidString)
        case .progress: return progress(uid).document(row.id.uuidString)
        case .route, .waypoint, .clue, .leg:
            guard let root = row.root else { throw SyncFailure.invalid }
            return items(uid, adventure: root).document(row.id.uuidString)
        }
    }

    private func privateImagePath(for row: RecordDTO, uid: String) -> String? {
        switch row.kind {
        case .profile: "avatars/\(uid)"
        case .adventure: "covers/\(uid)/\(row.id.uuidString)"
        case .clue: "clues/\(uid)/\(row.id.uuidString)"
        default: nil
        }
    }

    private static func releaseImagePath(uid: String, adventure: UUID, version: UUID, item: UUID) -> String {
        "releases/\(uid)/\(adventure.uuidString)/\(version.uuidString)/\(item.uuidString)"
    }

    // MARK: Push

    /// The outcome of one confirmed write.
    struct PushResult: Sendable {
        /// What the server now holds.
        let written: Payload
        /// The write merged in another device's edits, which this device has yet to apply.
        let merged: Bool
    }

    /// Writes one record in a transaction that first reads the server version.
    ///
    /// A version mismatch is a conflict: another device wrote since this one last synced.
    /// The local write lands last, so it wins where both sides changed a field. Fields only
    /// the other device changed are kept (`Payload.merge`). A deletion always wins, as the newer change.
    /// Device clocks are never compared.
    func push(_ row: RecordDTO, uid: String) async throws -> PushResult {
        try Task.checkCancellation()
        let path = privateImagePath(for: row, uid: uid)
        let baseDigest = row.base.flatMap { try? JSONDecoder().decode(Payload.self, from: $0) }?.imageDigest
        let imageChanged = row.base == nil || baseDigest != row.payload.imageDigest
        if !row.deleted, imageChanged, let image = row.image, let path {
            try await upload(image, to: path)
        }
        try Task.checkCancellation()
        let ref = try reference(for: row, uid: uid)
        let expected = row.version
        let result = try await db.runTransaction { transaction, errorPointer -> Any? in
            do {
                let current = try transaction.getDocument(ref)
                let data = current.data()
                let seen = (data?["updatedAt"] as? Timestamp).map(RecordDTO.micros)
                var out = row
                var merged = false
                if current.exists, seen != expected, !row.deleted, data?["deleted"] as? Bool != true,
                   let map = data?["payload"] as? [String: Any],
                   let remote = try? Firestore.Decoder().decode(Payload.self, from: map) {
                    let payload = Payload.merge(local: row.payload, remote: remote, base: row.base)
                    if payload.encodedBase != row.payload.encodedBase {
                        out.payload = payload
                        out.mutation = UUID()
                        merged = true
                    }
                }
                let imagePath = out.deleted || out.payload.imageDigest == nil ? nil : path
                // The server requires a username even when none is reserved. This client
                // doesn't edit handles, so preserve the current one on every transaction retry.
                let username = data?["username"] as? String ?? ""
                transaction.setData(try out.privateDocument(imagePath: imagePath, username: username), forDocument: ref)
                return PushResult(written: out.payload, merged: merged)
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
        guard let pushed = result as? PushResult else { throw SyncFailure.invalid }
        return pushed
    }

    // MARK: Pull

    /// One server read of the whole account, used when a guest attaches to an account.
    func fetchAccount(uid: String) async throws -> AccountSnapshot {
        let profileSnapshot = try await profile(uid).getDocument(source: .server)
        try Task.checkCancellation()
        let profileRow = try profileSnapshot.data().map { try RecordDTO(document: $0, root: nil) }
        var progressRows = [UUID: RecordDTO]()
        for doc in try await progress(uid).getDocuments(source: .server).documents {
            let row = try RecordDTO(document: doc.data(), root: UUID(uuidString: doc.documentID))
            progressRows[row.id] = row
        }
        try Task.checkCancellation()
        var groups = [[RecordDTO]]()
        for doc in try await adventures(uid).getDocuments(source: .server).documents {
            try Task.checkCancellation()
            let root = try RecordDTO(document: doc.data(), root: UUID(uuidString: doc.documentID))
            var group = [root]
            for item in try await items(uid, adventure: root.id).getDocuments(source: .server).documents {
                group.append(try RecordDTO(document: item.data(), root: root.id))
            }
            if let progress = progressRows[root.id] { group.append(progress) }
            groups.append(group)
        }
        return AccountSnapshot(profile: profileRow, adventures: groups)
    }

    /// Downloads the images of `rows` whose ids are in `ids`.
    func attachImages(_ rows: [RecordDTO], ids: Set<UUID>) async throws -> [RecordDTO] {
        var result = rows
        for index in result.indices where ids.contains(result[index].id) {
            try Task.checkCancellation()
            if let path = result[index].imagePath, !result[index].deleted {
                result[index].image = try await download(path)
            }
        }
        return result
    }

    /// The items and images of a public release, plus the author's avatar.
    func fetchRelease(_ listing: Listing) async throws -> (rows: [RecordDTO], avatar: Data?) {
        let docs = try await release(listing.id, creator: listing.creator, version: listing.version)
            .getDocuments(source: .server).documents
        var rows = try docs.map { try RecordDTO(document: $0.data(), root: listing.id) }
        rows = try await attachImages(rows, ids: Set(rows.map(\.id)))
        let avatar = try? await download("avatars/\(listing.creator)")
        return (rows, avatar)
    }

    // MARK: Publication

    /// Uploads a complete release, then points the public listing at it.
    /// Guests keep seeing the previous version until the listing write succeeds.
    func publish(_ release: Release, adventure: UUID, uid: String, nickname: String) async throws {
        guard let root = release.items.first(where: { $0.kind == .adventure && $0.id == adventure }),
              root.image != nil, let title = root.payload.title else { throw SyncFailure.invalid }
        let items = self.release(adventure, creator: uid, version: release.version)
        var batch = db.batch()
        var pending = 0
        for item in release.items {
            try Task.checkCancellation()
            var path: String?
            if let image = item.image {
                path = Self.releaseImagePath(uid: uid, adventure: adventure, version: release.version, item: item.id)
                try await upload(image, to: path!)
            }
            batch.setData(try item.publicDocument(imagePath: path), forDocument: items.document(item.id.uuidString))
            pending += 1
            if pending == 400 {
                try Task.checkCancellation()
                try await batch.commit()
                batch = db.batch()
                pending = 0
            }
        }
        try Task.checkCancellation()
        if pending > 0 { try await batch.commit() }

        try Task.checkCancellation()
        let entry = listings.document(adventure.uuidString)
        let previous = try await entry.getDocument(source: .server)
        try Task.checkCancellation()
        try await entry.setData([
            "creatorId": uid,
            "version": release.version.uuidString,
            "title": title,
            "username": previous.data()?["username"] as? String ?? "",
            "nickname": nickname,
            "coverPath": Self.releaseImagePath(uid: uid, adventure: adventure, version: release.version, item: adventure),
            "updatedAt": FieldValue.serverTimestamp(),
            "count": release.items.count
        ])
        if let old = (previous.data()?["version"] as? String).flatMap(UUID.init(uuidString:)), old != release.version {
            await discardRelease(adventure: adventure, uid: uid, version: old)
        }
    }

    /// Removes the listing, which also revokes public reads of its releases.
    func unpublish(adventure: UUID, uid: String) async throws {
        try Task.checkCancellation()
        let entry = listings.document(adventure.uuidString)
        let current = try await entry.getDocument(source: .server)
        guard let data = current.data(), data["creatorId"] as? String == uid else { return }
        try Task.checkCancellation()
        try await entry.delete()
        if let version = (data["version"] as? String).flatMap(UUID.init(uuidString:)) {
            await discardRelease(adventure: adventure, uid: uid, version: version)
        }
    }

    /// Best-effort cleanup. Copies keep their own image bytes, so nothing depends on these.
    private func discardRelease(adventure: UUID, uid: String, version: UUID) async {
        guard let docs = try? await release(adventure, creator: uid, version: version).getDocuments(source: .server) else { return }
        for doc in docs.documents {
            if let path = doc.data()["imagePath"] as? String {
                try? await storage.reference(withPath: path).delete()
            }
            try? await doc.reference.delete()
        }
    }

    // MARK: Account deletion

    /// Deletes everything the account owns in Firestore and Storage. Signing out never calls this.
    func deleteAccountData(uid: String) async throws {
        for listing in try await listings.whereField("creatorId", isEqualTo: uid).getDocuments(source: .server).documents {
            if let id = UUID(uuidString: listing.documentID) { try await unpublish(adventure: id, uid: uid) }
        }
        // Superseded releases whose cleanup failed. Every release has a cover, so Storage lists them all.
        for adventure in try await storage.reference(withPath: "releases/\(uid)").listAll().prefixes {
            for version in try await adventure.listAll().prefixes {
                if let a = UUID(uuidString: adventure.name), let v = UUID(uuidString: version.name) {
                    await discardRelease(adventure: a, uid: uid, version: v)
                }
                for item in try await version.listAll().items { try await item.delete() }
            }
        }
        for adventure in try await adventures(uid).getDocuments(source: .server).documents {
            if let id = UUID(uuidString: adventure.documentID) { try await deleteAll(in: items(uid, adventure: id)) }
            try await adventure.reference.delete()
        }
        try await deleteAll(in: progress(uid))
        for folder in ["covers", "clues"] {
            for item in try await storage.reference(withPath: "\(folder)/\(uid)").listAll().items { try await item.delete() }
        }
        try? await storage.reference(withPath: "avatars/\(uid)").delete()
        try await profile(uid).delete()
    }

    private func deleteAll(in collection: CollectionReference) async throws {
        let documents = try await collection.getDocuments(source: .server).documents
        for start in stride(from: 0, to: documents.count, by: 400) {
            let batch = db.batch()
            for document in documents[start..<min(start + 400, documents.count)] { batch.deleteDocument(document.reference) }
            try await batch.commit()
        }
    }

    // MARK: Storage

    /// Uploads JPEG bytes unless Storage already holds the same bytes.
    private func upload(_ data: Data, to path: String) async throws {
        let jpeg = Self.jpeg(data)
        let ref = storage.reference(withPath: path)
        let md5 = Data(Insecure.MD5.hash(data: jpeg)).base64EncodedString()
        if let existing = try? await ref.getMetadata(), existing.md5Hash == md5 { return }
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        _ = try await ref.putDataAsync(jpeg, metadata: metadata)
    }

    private func download(_ path: String) async throws -> Data {
        try await storage.reference(withPath: path).data(maxSize: Self.maxImageSize)
    }

    /// Storage rules accept JPEG only. Most images already are.
    private static func jpeg(_ data: Data) -> Data {
        if data.starts(with: [0xFF, 0xD8]) { return data }
        return UIImage(data: data)?.jpegData(compressionQuality: 0.85) ?? data
    }
}
