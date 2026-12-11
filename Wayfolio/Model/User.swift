//
//  User.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import Foundation
import SwiftUI
import SwiftData

@Model class User {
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
    
    init(username: String, nickname: String, intro: String? = nil, avatar: Data? = nil, motto: String? = nil) {
        self.username = username
        self.nickname = nickname
        self.intro = intro
        self.avatar = avatar
        self.motto = motto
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

    /// Username of the on-device profile, used until Firebase Auth supplies a real user.
    static let localUsername = "zaka"
    /// Username of the extra sample profile that owns adventures the local user does not.
    static let otherUsername = "guest"

    /// Preview and first-launch profile, used until Firebase Auth supplies a real user.
    static var sample: User {
        User(
            username: localUsername,
            nickname: "ZAKA",
            intro: "I plan adventures and follow the clues wherever they lead.",
            avatar: UIImage(imageLiteralResourceName: "apple").jpegData(compressionQuality: 0.8),
            motto: "Follow the clues."
        )
    }

    /// Another profile, used so sample data can include adventures the local user does not own.
    static var otherSample: User {
        User(
            username: otherUsername,
            nickname: "Guest",
            intro: "I publish adventures for others to try."
        )
    }

    /// Returns the local profile, or inserts `sample` if the store has none.
    static func ensureLocal(in context: ModelContext) -> User {
        let username = localUsername
        var descriptor = FetchDescriptor<User>(predicate: #Predicate { $0.username == username })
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
