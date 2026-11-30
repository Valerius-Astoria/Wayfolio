//
//  UserView.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import SwiftUI
import PhotosUI
import SwiftData

/// The signed-in profile: avatar, names, motto, intro, and a link to adventures this user owns.
struct UserView: View {
    @Bindable var user: User
    @Environment(MapModel.self) private var mapModel
    @Environment(\.modelContext) private var modelContext
    @State private var editMode: EditMode = .inactive
    @State private var path = NavigationPath()
    @State private var selectedPhoto: PhotosPickerItem?
    @FocusState private var isTextFieldFocused: Bool

    private var isEditing: Bool { editMode.isEditing }

    init(user: User, startsEditing: Bool = false) {
        self.user = user
        _editMode = State(initialValue: startsEditing ? .active : .inactive)
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    UserProfileHeader(user: user, isEditing: isEditing, selectedPhoto: $selectedPhoto)

                    if isEditing {
                        HStack {
                            Text("Username").padding(.trailing, 5)
                            TextField("Username", text: $user.username)
                                .foregroundStyle(.secondary)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($isTextFieldFocused)
                        }
                        HStack {
                            Text("Nickname").padding(.trailing, 5)
                            TextField("Nickname", text: $user.nickname)
                                .foregroundStyle(.secondary)
                                .focused($isTextFieldFocused)
                        }
                        HStack {
                            Text("Motto").padding(.trailing, 5)
                            TextField("Motto", text: $user.motto.orEmpty)
                                .foregroundStyle(.secondary)
                                .focused($isTextFieldFocused)
                        }
                    }
                }

                Section("Introduction") {
                    if isEditing {
                        TextField("Intro", text: $user.intro.orEmpty, axis: .vertical)
                            .lineLimit(1...)
                            .focused($isTextFieldFocused)
                    } else if let intro = user.intro, !intro.isEmpty {
                        ExpandableText(intro)
                    } else {
                        Text("No introduction")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Adventures") {
                    NavigationLink(value: user) {
                        Label("My adventures", systemImage: "map.fill")
                    }
                }
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(user.nickname)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .toolbar {
                EditButton()
            }
            .environment(\.editMode, $editMode)
            .navigationDestination(for: User.self) { ownedBy in
                MyAdventuresView(user: ownedBy)
            }
            .mapSheetDestinations()
        }
        .environment(\.sheetPath, $path)
        .environment(\.sheetStack, .user)
        .onChange(of: path.count) { oldCount, newCount in
            guard newCount < oldCount else { return }
            mapModel.discardDrafts(in: .user, deeperThan: newCount, in: modelContext)
        }
        .onChange(of: selectedPhoto) { _, newItem in
            Task { await loadAvatar(from: newItem) }
        }
        .onChange(of: isEditing) { _, editing in
            if !editing {
                try? modelContext.save()
            }
        }
    }

    private func loadAvatar(from item: PhotosPickerItem?) async {
        guard let data = try? await item?.loadTransferable(type: Data.self) else { return }
        user.avatar = data
        try? modelContext.save()
    }
}

#Preview {
    UserView(user: User.ensureLocal(in: SampleData.shared.modelContainer.mainContext))
        .modelContainer(SampleData.shared.modelContainer)
        .environment(MapModel())
}

#Preview("Editing") {
    UserView(user: User.ensureLocal(in: SampleData.shared.modelContainer.mainContext), startsEditing: true)
        .modelContainer(SampleData.shared.modelContainer)
        .environment(MapModel())
}
