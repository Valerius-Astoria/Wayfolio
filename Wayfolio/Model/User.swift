//
//  User.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import Foundation
import SwiftData
import SwiftUI

@Model class User {
    /// Profile id. Sample profiles use a fixed id so previews stay stable.
    var uid: String
    var username: String
    var nickname: String
    var intro: String?
    var motto: String?
    
    /// Adventure ids the user pinned in Search, newest pin first.
    var pinnedAdventureIDs: [UUID] = []
    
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

    /// True when this profile is the local user. The guest sample is the other author.
    var isSignedInUser: Bool {
        uid != Self.guestUID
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

    /// Fixed id for the local profile.
    static let previewUID = "preview-zaka"
    /// Username of the preview profile.
    static let previewUsername = "zaka"
    /// Fixed id for the sample author who publishes adventures the signed-in user does not own.
    static let guestUID = "guest"
    /// Username of the extra sample profile that owns adventures the signed-in user does not.
    static let otherUsername = "guest"

    /// The local profile.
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

    /// The local user's profile, creating it when the store does not have one yet.
    static func signedIn(in context: ModelContext) -> User? {
        ensureLocal(in: context)
    }

    /// Returns the local profile. An existing non-guest user is kept; otherwise the sample profile is inserted.
    static func ensureLocal(in context: ModelContext) -> User {
        let guest = guestUID
        var existingDescriptor = FetchDescriptor<User>(predicate: #Predicate { $0.uid != guest })
        existingDescriptor.fetchLimit = 1
        if let existing = try? context.fetch(existingDescriptor).first {
            return existing
        }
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
