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
    
    init(username: String, nickname: String, intro: String? = nil, avatar: Data? = nil, motto: String? = nil) {
        self.username = username
        self.nickname = nickname
        self.intro = intro
        self.avatar = avatar
        self.motto = motto
    }
    
    /// Copies `adventure` onto this user and inserts the copy into the store.
    @discardableResult
    func add(_ adventure: Adventure) -> Adventure {
        let copy = adventure.copied(for: self)
        modelContext?.insert(copy)
        try? modelContext?.save()
        return copy
    }

    /// Preview and first-launch profile, used until Firebase Auth supplies a real user.
    static var sample: User {
        User(
            username: "zaka",
            nickname: "ZAKA",
            intro: "I plan adventures and follow the clues wherever they lead."
        )
    }

    /// Returns the first stored user, or inserts `sample` if the store has none.
    static func ensureLocal(in context: ModelContext) -> User {
        if let existing = try? context.fetch(FetchDescriptor<User>()).first {
            return existing
        }
        let user = User.sample
        context.insert(user)
        return user
    }
}
