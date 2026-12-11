//
//  PublicProfileView.swift
//  Wayfolio
//

import PhotosUI
import SwiftData
import SwiftUI

/// Pushed onto a sheet stack to show another user's public profile.
struct PublicProfile: Hashable {
    let userID: PersistentIdentifier
}

/// A read-only profile: avatar, names, motto, introduction, and published adventures.
struct PublicProfileView: View {
    @Bindable var user: User
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        List {
            Section {
                UserProfileHeader(user: user, isEditing: false, selectedPhoto: $selectedPhoto)
            }

            Section("Introduction") {
                if let intro = user.intro, !intro.isEmpty {
                    ExpandableText(intro)
                } else {
                    Text("No introduction yet.")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Adventures") {
                NavigationLink(value: AuthorAdventuresPage(userID: user.persistentModelID)) {
                    Label("Published Adventures", systemImage: "globe")
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle(user.nickname)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
    }
}

struct PublicProfileDestination: View {
    let userID: PersistentIdentifier
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        if let user = model(userID) {
            PublicProfileView(user: user)
        } else {
            ContentUnavailableView("Profile Unavailable", systemImage: "person.crop.circle.badge.questionmark", description: Text("This profile could not be opened."))
        }
    }

    private func model(_ id: PersistentIdentifier) -> User? {
        modelContext.model(for: id) as? User
    }
}
