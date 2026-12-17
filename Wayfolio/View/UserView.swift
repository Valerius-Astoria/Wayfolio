//
//  UserView.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import PhotosUI
import SwiftData
import SwiftUI

/// The local profile: avatar, names, motto, intro, and a link to adventures this user owns.
struct UserView: View {
    @Bindable var user: User
    @Environment(MapModel.self) private var mapModel
    @Environment(\.modelContext) private var modelContext
    @State private var editMode: EditMode = .inactive
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var framingImage: FramingImage?
    @State private var isAuthenticating = false
    @State private var accountRequest: AccountRequest?
    @State private var accountBusy: AccountRequest?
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
            .modifier(AccountFlows(isAuthenticating: $isAuthenticating, request: $accountRequest, busy: $accountBusy))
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
                isAuthenticating: $isAuthenticating,
                accountRequest: $accountRequest,
                accountBusy: accountBusy,
                selectedPhoto: $selectedPhoto,
                isTextFieldFocused: $isTextFieldFocused
            )
            .navigationTitle(user.nickname)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isEditing ? "Done" : "Edit") {
                        withAnimation {
                            editMode = isEditing ? .inactive : .active
                        }
                    }
                }
            }
            .environment(\.editMode, $editMode)
            .navigationDestination(for: User.self) { ownedBy in
                MyAdventuresView(user: ownedBy)
            }
            .navigationDestination(for: AboutDetailView.Page.self) { page in
                AboutDetailView(page: page)
            }
            .mapSheetDestinations()
        }
        .environment(\.sheetPath, $mapModel.userNavigationPath)
        .environment(\.sheetStack, .user)
        .onChange(of: mapModel.userNavigationPath.count) { oldCount, newCount in
            mapModel.handleNavigationPop(from: oldCount, to: newCount, listDepth: 1)
        }
    }
}

private struct UserProfileList: View {
    @Bindable var user: User
    @AppStorage(AppPreferenceKey.darkMode) private var darkMode: Bool?
    @AppStorage(AppPreferenceKey.language) private var language: String?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale
    @Environment(SyncEngine.self) private var sync: SyncEngine?
    let isEditing: Bool
    @Binding var isAuthenticating: Bool
    @Binding var accountRequest: AccountRequest?
    let accountBusy: AccountRequest?
    @Binding var selectedPhoto: PhotosPickerItem?
    var isTextFieldFocused: FocusState<Bool>.Binding

    var body: some View {
        List {
            Section {
                UserProfileHeader(
                    user: user,
                    isEditing: isEditing,
                    selectedPhoto: $selectedPhoto,
                    onAuth: sync == nil || isSignedIn || isEditing ? nil : { isAuthenticating = true }
                )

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
            .disabled(isEditing)

            Section("Settings") {
                Group {
                    themeRow
                    languageRow
                }
                .listRowInsets(.vertical, 0)
            }
            .disabled(isEditing)

            Section("About") {
                NavigationLink("Terms of Use", value: AboutDetailView.Page.terms)
                NavigationLink("Support & Feedback", value: AboutDetailView.Page.contact)
            }
            .disabled(isEditing)

            if needsSignIn {
                Section {
                    Text("Log in again to keep syncing.")
                        .foregroundStyle(.secondary)
                }
            }
            if isSignedIn || needsSignIn {
                AccountSection(request: $accountRequest, busy: accountBusy)
                    .disabled(isEditing)
            }
        }
        .listStyle(.plain)
        .scrollDismissesKeyboard(.interactively)
    }

    private var isSignedIn: Bool {
        if case .signedIn = sync?.account { true } else { false }
    }

    private var needsSignIn: Bool {
        if case .needsSignIn = sync?.account { true } else { false }
    }

    private var themeRow: some View {
        let isDark = darkMode ?? (colorScheme == .dark)

        return HStack {
            Text("Theme")
                .foregroundStyle(isEditing ? .secondary : .primary)
            Spacer()
            Button {
                darkMode = !isDark
            } label: {
                Circle()
                    .fill(isDark ? .black : .white)
                    .overlay {
                        Circle()
                            .strokeBorder(
                                isEditing ? Color.secondary.opacity(0.4) : Color.primary.opacity(0.5),
                                lineWidth: 1
                            )
                    }
                    .opacity(isEditing ? 0.5 : 1)
                    .frame(width: 20, height: 20)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Theme")
            .accessibilityValue(isDark ? Text("Dark") : Text("Light"))
        }
    }

    private var languageRow: some View {
        let isChinese = language.map { $0 == "zh-Hans" } ?? (locale.language.languageCode?.identifier == "zh")

        return HStack {
            Text("Language")
                .foregroundStyle(isEditing ? .secondary : .primary)
            Spacer()
            Button {
                language = isChinese ? "en" : "zh-Hans"
            } label: {
                Text(verbatim: isChinese ? "中" : "En")
                    .font(.body.bold())
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Language")
            .accessibilityValue(isChinese ? Text("Chinese") : Text("English"))
        }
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
