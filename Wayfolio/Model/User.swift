//
//  User.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import Foundation
import SwiftData
import SwiftUI

@Model nonisolated class User: SyncModel {
    var syncState: SyncState = SyncState.dirty
    var remoteVersion: Int64?
    var deletedAt: Date?
    var mutationID = UUID()
    var fingerprint: String?
    /// The payload last confirmed by the server, the base for merging concurrent edits.
    var syncBase: Data?
    var id = UUID()
    var updatedAt = Date.now

    /// Profile id. Sample profiles use a fixed id so previews stay stable.
    var uid: String?
    var isLocal = false
    var nickname: String
    var intro: String?
    var motto: String?
    
    /// Adventure ids the user pinned in Search, newest pin first.
    var pinnedAdventureIDs: [UUID] = []
    
    @Attribute(.externalStorage)
    var avatar: Data?
    @Relationship(deleteRule: .cascade, inverse: \Adventure.owner)
    var allMyAdventures: [Adventure] = []
    var myAdventures: [Adventure] {
        get { allMyAdventures.filter { $0.deletedAt == nil } }
        set { allMyAdventures = newValue + allMyAdventures.filter { $0.deletedAt != nil } }
    }
    /// Adventures this user created. Copies keep pointing at the original creator.
    @Relationship(deleteRule: .deny, inverse: \Adventure.creator)
    var allCreatedAdventures: [Adventure] = []
    var createdAdventures: [Adventure] {
        get { allCreatedAdventures.filter { $0.deletedAt == nil } }
        set { allCreatedAdventures = newValue + allCreatedAdventures.filter { $0.deletedAt != nil } }
    }
    
    init(uid: String?, nickname: String, intro: String? = nil, avatar: Data? = nil, motto: String? = nil) {
        self.uid = uid
        self.isLocal = uid == nil || uid == Self.previewUID
        self.nickname = nickname
        self.intro = intro
        self.avatar = avatar
        self.motto = motto
    }

    /// True when this profile is the local user. The guest sample is the other author.
    var isSignedInUser: Bool {
        isLocal
    }
    
    /// The one copy of `adventure` this user already keeps, if they have added it.
    func copy(of adventure: Adventure) -> Adventure? {
        myAdventures.first { $0.sourceAdventureId == adventure.id && $0.publishedVersion == adventure.publishedVersion }
    }

    /// Copies `adventure` onto this user. A published version can be copied only once.
    @discardableResult
    func add(_ adventure: Adventure) -> Adventure {
        if let existing = copy(of: adventure) {
            return existing
        }
        let copy = adventure.copied(for: self)
        modelContext?.insert(copy)
        try? modelContext?.save()
        return copy
    }

    /// Fixed id for the local profile.
    static let previewUID = "preview-zaka"
    /// Fixed id for the sample author who publishes adventures the signed-in user does not own.
    static let guestUID = "guest"

    /// The local profile.
    static var sample: User {
        User(
            uid: previewUID,
            nickname: "ZAKA",
            intro: "I plan adventures and follow the clues wherever they lead.",
            avatar: UIImage(imageLiteralResourceName: "apple").jpegData(compressionQuality: 0.8),
            motto: "Follow the clues."
        )
    }

    /// Another profile, used so sample data can include adventures the local user does not own.
    static var otherSample: User {
        User(
            uid: guestUID,
            nickname: "Guest",
            intro: "I publish adventures for others to try."
        )
    }

    /// The local user's profile, creating it when the store does not have one yet.
    static func signedIn(in context: ModelContext) -> User? {
        ensureLocal(in: context)
    }

    @discardableResult
    static func ensureLocal(in context: ModelContext) -> User {
        var descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.isLocal })
        descriptor.fetchLimit = 1
        if let existing = try? context.fetch(descriptor).first { return existing }
        let user = User(uid: nil, nickname: String(appLocalized: "Guest"))
        context.insert(user)
        return user
    }
}
