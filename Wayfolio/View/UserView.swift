//
//  UserView.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import FirebaseAuth
import GoogleSignIn
import PhotosUI
import SwiftData
import SwiftUI

/// The signed-in profile: avatar, names, motto, intro, and a link to adventures this user owns.
struct UserView: View {
    @Bindable var user: User
    @Environment(MapModel.self) private var mapModel
    @Environment(\.modelContext) private var modelContext
    @State private var editMode: EditMode = .inactive
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var framingImage: FramingImage?
    @FocusState private var isTextFieldFocused: Bool

    private var isEditing: Bool { editMode.isEditing }

    init(user: User, startsEditing: Bool = false) {
        self.user = user
        _editMode = State(initialValue: startsEditing ? .active : .inactive)
    }

    var body: some View {
        navigationRoot
            .onChange(of: selectedPhoto) { _, newItem in
                guard newItem != nil else { return }
                Task {
                    let framed = await FramingImage.load(from: newItem)
                    selectedPhoto = nil
                    framingImage = framed
                }
            }
            .fullScreenCover(item: $framingImage) { framing in
                ImageFramer(
                    image: framing.image,
                    kind: .avatar,
                    onCancel: { framingImage = nil },
                    onChoose: { data in
                        user.avatar = data
                        try? modelContext.save()
                        framingImage = nil
                    }
                )
            }
            .onChange(of: isEditing) { _, editing in
                if !editing {
                    try? modelContext.save()
                }
            }
    }

    private var navigationRoot: some View {
        @Bindable var mapModel = mapModel
        return NavigationStack(path: $mapModel.userNavigationPath) {
            UserProfileList(
                user: user,
                isEditing: isEditing,
                selectedPhoto: $selectedPhoto,
                isTextFieldFocused: $isTextFieldFocused,
                signOut: signOut
            )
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
        .environment(\.sheetPath, $mapModel.userNavigationPath)
        .environment(\.sheetStack, .user)
        .onChange(of: mapModel.userNavigationPath.count) { oldCount, newCount in
            mapModel.handleNavigationPop(from: oldCount, to: newCount, listDepth: 1)
        }
    }

    private func signOut() {
        try? Auth.auth().signOut()
        GIDSignIn.sharedInstance.signOut()
    }
}

private struct UserProfileList: View {
    @Bindable var user: User
    let isEditing: Bool
    @Binding var selectedPhoto: PhotosPickerItem?
    var isTextFieldFocused: FocusState<Bool>.Binding
    let signOut: () -> Void

    var body: some View {
        List {
            Section {
                UserProfileHeader(user: user, isEditing: isEditing, selectedPhoto: $selectedPhoto)

                if isEditing {
                    HStack {
                        Text("Nickname").padding(.trailing, 5)
                        TextField("Nickname", text: $user.nickname)
                            .foregroundStyle(.secondary)
                            .focused(isTextFieldFocused)
                    }
                    HStack {
                        Text("Motto").padding(.trailing, 5)
                        TextField("Motto", text: $user.motto.orEmpty)
                            .foregroundStyle(.secondary)
                            .focused(isTextFieldFocused)
                    }
                }
            }

            Section("Introduction") {
                if isEditing {
                    TextField("Introduction", text: $user.intro.orEmpty, axis: .vertical)
                        .lineLimit(1...)
                        .focused(isTextFieldFocused)
                } else if let intro = user.intro, !intro.isEmpty {
                    ExpandableText(intro)
                } else {
                    Text("No introduction yet.")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Adventures") {
                NavigationLink(value: user) {
                    Label("My Adventures", systemImage: "map.fill")
                }
            }

            Section {
                Button("Sign Out", role: .destructive, action: signOut)
            }
        }
        .listStyle(.plain)
        .scrollDismissesKeyboard(.interactively)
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
