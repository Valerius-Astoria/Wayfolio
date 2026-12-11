//
//  User.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import FirebaseAuth
import Foundation
import SwiftData
import SwiftUI

@Model class User {
    /// Firebase Auth user id. Sample profiles use a fixed id so previews stay stable.
    var uid: String
    var username: String
    var nickname: String
    var intro: String?
    var motto: String?
    
    @Attribute(.externalStorage)
    var avatar: Data?
    @Relationship(deleteRule: .cascade, inverse: \Adventure.owner)
    var myAdventures: [Adventure] = []
    /// Adventures this user created. Copies keep pointing at the original creator.
    @Relationship(deleteRule: .deny, inverse: \Adventure.creator)
    var createdAdventures: [Adventure] = []
    
    init(uid: String, username: String, nickname: String, intro: String? = nil, avatar: Data? = nil, motto: String? = nil) {
        self.uid = uid
        self.username = username
        self.nickname = nickname
        self.intro = intro
        self.avatar = avatar
        self.motto = motto
    }

    /// True when this profile belongs to the Firebase user who is signed in.
    var isSignedInUser: Bool {
        uid == Auth.auth().currentUser?.uid
    }
    
    /// The one copy of `adventure` this user already keeps, if they have added it.
    func copy(of adventure: Adventure) -> Adventure? {
        myAdventures.first { $0.sourceAdventureId == adventure.id }
    }

    /// Copies `adventure` onto this user. A public adventure can be copied only once.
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

    /// Fixed id for the preview profile. It is not a Firebase user.
    static let previewUID = "preview-zaka"
    /// Username of the preview profile.
    static let previewUsername = "zaka"
    /// Fixed id for the sample author who publishes adventures the signed-in user does not own.
    static let guestUID = "guest"
    /// Username of the extra sample profile that owns adventures the signed-in user does not.
    static let otherUsername = "guest"

    /// Preview profile. The signed-in user is created after they choose a username.
    static var sample: User {
        User(
            uid: previewUID,
            username: previewUsername,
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
            username: otherUsername,
            nickname: "Guest",
            intro: "I publish adventures for others to try."
        )
    }

    /// The signed-in user's local profile, after username setup has saved it.
    static func signedIn(in context: ModelContext) -> User? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        var descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.uid == uid })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// Saves the server profile locally. An existing row keeps its username.
    static func adopt(uid: String, username: String, nickname: String, motto: String?, intro: String?, in context: ModelContext) {
        var descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.uid == uid })
        descriptor.fetchLimit = 1
        if let existing = try? context.fetch(descriptor).first {
            existing.nickname = nickname
            if existing.motto == nil { existing.motto = motto }
            if existing.intro == nil { existing.intro = intro }
            try? context.save()
            return
        }
        let user = User(uid: uid, username: username, nickname: nickname, intro: intro, motto: motto)
        context.insert(user)
        try? context.save()
    }

    /// Returns the preview profile, or inserts `sample` if the preview store has none.
    static func ensureLocal(in context: ModelContext) -> User {
        let uid = previewUID
        var descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.uid == uid })
        descriptor.fetchLimit = 1
        if let existing = try? context.fetch(descriptor).first {
            if existing.avatar == nil {
                existing.avatar = UIImage(imageLiteralResourceName: "apple").jpegData(compressionQuality: 0.8)
            }
            if existing.motto == nil { existing.motto = "Follow the clues." }
            if existing.intro == nil {
                existing.intro = "I plan adventures and follow the clues wherever they lead."
            }
            return existing
        }
        let user = User.sample
        context.insert(user)
        return user
    }
}
