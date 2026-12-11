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
    @Environment(\.sheetPath) private var sheetPath
    @State private var selectedPhoto: PhotosPickerItem?

    private var publishedAdventures: [Adventure] {
        user.myAdventures
            .filter(\.isPublished)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            Section {
                UserProfileHeader(user: user, isEditing: false, selectedPhoto: $selectedPhoto)
            }

            Section("Introduction") {
                if let intro = user.intro, !intro.isEmpty {
                    ExpandableText(intro)
                } else {
                    Text("No introduction")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Published Adventures") {
                if publishedAdventures.isEmpty {
                    Text("No published adventures")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(publishedAdventures) { adventure in
                        AdventureRow(
                            adventure: adventure,
                            font: .caption.bold(),
                            isInDetailView: false,
                            onSelect: { sheetPath.wrappedValue.append(adventure) }
                        )
                    }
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
            ContentUnavailableView("Profile Unavailable", systemImage: "person.crop.circle.badge.questionmark")
        }
    }

    private func model(_ id: PersistentIdentifier) -> User? {
        modelContext.model(for: id) as? User
    }
}
