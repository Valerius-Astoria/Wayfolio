//
//  SearchSheet.swift
//  Wayfolio
//
//  Created by ZAKA on 11/22/26.
//

import SwiftUI
import PhotosUI
import SwiftData

/// Length buckets shared by the Search and My Adventures filters.
enum DayFilter: String, CaseIterable, Identifiable {
    case singleDay = "1 Day"
    case twoToThree = "2–3 Days"
    case fourPlus = "4+ Days"

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .singleDay: "1 Day"
        case .twoToThree: "2–3 Days"
        case .fourPlus: "4+ Days"
        }
    }

    func matches(_ dayCount: Int) -> Bool {
        switch self {
        case .singleDay: dayCount == 1
        case .twoToThree: (2...3).contains(dayCount)
        case .fourPlus: dayCount >= 4
        }
    }
}

/// Lists adventures and filters them as the user types. See `Adventure.search(query:in:)`.
///
/// Mine lists copies the user added. Public lists every published adventure.
struct SearchSheet: View {
    enum Scope: String, CaseIterable, Identifiable {
        case mine = "Mine"
        case publicAdventures = "Public"

        var id: Self { self }

        var title: LocalizedStringKey {
            switch self {
            case .mine: "Mine"
            case .publicAdventures: "Public"
            }
        }
    }

    @Query(sort: \Adventure.title) private var adventures: [Adventure]
    
    @State private var query = ""
    @State private var selectedTypes: Set<AdventureType> = []
    @State private var selectedDays: Set<DayFilter> = []
    @State private var scope: Scope = .publicAdventures
    @State private var adventurePendingRemoval: Adventure?
    /// True when Remove deletes an adventure this user published, rather than a copy they added.
    @State private var removalDeletesPublishedAdventure = false
    /// Set after a swipe adds an adventure, so the confirmation can name it.
    @State private var addedAdventureName: String?

    @Environment(MapModel.self) var mapModel
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        @Bindable var mapModel = mapModel
        
        NavigationStack(path: $mapModel.navigationPath) {
            List {
                ForEach(visibleAdventures) { adventure in
                    HStack(spacing: 8) {
                        AdventureRow(
                            adventure: adventure,
                            font: .caption.bold(),
                            isInDetailView: false,
                            onSelect: { open(adventure) }
                        )
                        if isPinned(adventure) {
                            Image(systemName: "pin.fill")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .onTapGesture { open(adventure) }
                    }
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button {
                            togglePin(adventure)
                        } label: {
                            Label(isPinned(adventure) ? String(localized: "Unpin") : String(localized: "Pin"), systemImage: isPinned(adventure) ? "pin.slash" : "pin")
                        }
                        .tint(isPinned(adventure) ? .gray : .orange)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if ownsPublished(adventure) {
                            Button {
                                removalDeletesPublishedAdventure = true
                                adventurePendingRemoval = adventure
                            } label: {
                                Label("Remove", systemImage: "minus")
                            }
                            .tint(.red.opacity(0.8))
                        } else if addedCopy(of: adventure) != nil {
                            Button {
                                removalDeletesPublishedAdventure = false
                                adventurePendingRemoval = adventure
                            } label: {
                                Label("Remove", systemImage: "minus")
                            }
                            .tint(.red.opacity(0.8))
                        } else {
                            Button {
                                addCopy(of: adventure)
                                addedAdventureName = adventure.title
                            } label: {
                                Label("Add", systemImage: "plus")
                            }
                            .tint(.green.opacity(0.8))
                        }
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if mapModel.sheetDetent != .fraction(0.15) {
                    filterBar
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search adventures")
            .overlay {
                if visibleAdventures.isEmpty {
                    if query.isEmpty && !hasActiveFilters {
                        if scope == .mine {
                            ContentUnavailableView(
                                "No Added Adventures",
                                systemImage: "plus.circle",
                                description: Text("Adventures you add from Search appear here.")
                            )
                        } else {
                            ContentUnavailableView(
                                "No Public Adventures",
                                systemImage: "globe",
                                description: Text("Published adventures from every author appear here.")
                            )
                        }
                    } else {
                        ContentUnavailableView.search
                    }
                }
            }
            .mapSheetDestinations()
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        guard let owner = User.signedIn(in: modelContext) else { return }
                        let adventure = Adventure(
                            title: String(localized: "New Adventure"),
                            subtitle: nil,
                            intro: "",
                            owner: owner,
                            creator: owner
                        )
                        modelContext.insert(adventure)
                        try? modelContext.save()
                        mapModel.select(adventure)
                        mapModel.isEditingAdventure = true
                        mapModel.sheetDetent = .large
                        mapModel.navigationPath.append(adventure)
                        mapModel.beginDraft(adventure, depth: mapModel.navigationPath.count, stack: .map)
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .environment(\.sheetPath, $mapModel.navigationPath)
        .environment(\.sheetStack, .map)
        .onChange(of: adventures.map(\.id)) { _, ids in
            // Drop pins whose adventure no longer exists.
            let live = Set(ids)
            guard let user = signedInUser,
                  user.pinnedAdventureIDs.contains(where: { !live.contains($0) }) else { return }
            user.pinnedAdventureIDs.removeAll { !live.contains($0) }
            try? modelContext.save()
        }
        .sheet(isPresented: Binding(
            get: { adventurePendingRemoval != nil },
            set: { if !$0 { adventurePendingRemoval = nil } }
        )) {
            AdventureRemovedPrompt(
                message: removalMessage,
                buttonTitle: removalDeletesPublishedAdventure ? String(localized: "Delete") : String(localized: "Remove"),
                onConfirm: {
                    if let adventure = adventurePendingRemoval {
                        if removalDeletesPublishedAdventure {
                            deletePublished(adventure)
                        } else {
                            removeAddedCopy(of: adventure)
                        }
                    }
                    adventurePendingRemoval = nil
                }
            )
        }
        .sheet(isPresented: Binding(
            get: { addedAdventureName != nil },
            set: { if !$0 { addedAdventureName = nil } }
        )) {
            AdventureAddedPrompt {
                addedAdventureName = nil
            }
        }
    }

    private var removalMessage: String {
        let name = adventurePendingRemoval?.title ?? String(localized: "this adventure")
        if removalDeletesPublishedAdventure {
            return String(localized: "You published “\(name)”. Removing it permanently deletes the original, including its routes, places, and clues. This cannot be undone.")
        }
        return String(localized: "“\(name)” will be removed from My Adventures. The published original stays available in Search.")
    }

    /// Three single-line filter menus pinned directly below the search bar.
    private var filterBar: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                // 1. Kind Filter Menu
                Menu {
                    ForEach(AdventureType.allCases, id: \.self) { type in
                        Toggle(isOn: typeBinding(type)) {
                            Label(type.label.name, systemImage: type.label.icon)
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Type", isActive: !selectedTypes.isEmpty)
                }

                Menu {
                    ForEach(DayFilter.allCases) { option in
                        Toggle(isOn: dayBinding(option)) {
                            Text(option.title)
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Days", isActive: !selectedDays.isEmpty)
                }

                Menu {
                    Picker("Scope", selection: $scope) {
                        ForEach(Scope.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .menuActionDismissBehavior(.disabled)
                } label: {
                    FilterMenuLabel(
                        title: scope.title,
                        isActive: scope == .mine
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private var hasActiveFilters: Bool {
        !selectedTypes.isEmpty || !selectedDays.isEmpty
    }

    /// Mine shows copies the user added. Public shows every published adventure.
    /// Pinned adventures always stay on top, in pin order, even when they don't match the
    /// query or the filters. The rest of the list is filtered as usual.
    private var visibleAdventures: [Adventure] {
        let pool = scope == .mine
            ? adventures.filter { $0.isCopy && $0.owner.isSignedInUser }
            : adventures.filter(\.isPublished)

        let pinned = pinnedIDs.compactMap { id in
            pool.first { $0.id == id }
        }
        let pinnedSet = Set(pinned.map(\.id))

        let matches = Adventure.search(query: query, in: pool)
            .filter { matchesType($0) && matchesDays($0) && !pinnedSet.contains($0.id) }

        return pinned + matches
    }

    // MARK: - Pins

    private var signedInUser: User? { User.signedIn(in: modelContext) }

    /// The signed-in user's pinned adventure ids, newest pin first.
    private var pinnedIDs: [UUID] { signedInUser?.pinnedAdventureIDs ?? [] }

    private func isPinned(_ adventure: Adventure) -> Bool {
        pinnedIDs.contains(adventure.id)
    }

    private func togglePin(_ adventure: Adventure) {
        guard let user = signedInUser else { return }
        if let index = user.pinnedAdventureIDs.firstIndex(of: adventure.id) {
            user.pinnedAdventureIDs.remove(at: index)
        } else {
            user.pinnedAdventureIDs.insert(adventure.id, at: 0)
        }
        try? modelContext.save()
    }

    private func unpin(_ adventure: Adventure) {
        guard let user = signedInUser else { return }
        user.pinnedAdventureIDs.removeAll { $0 == adventure.id }
        try? modelContext.save()
    }

    // MARK: - Filters

    private func matchesType(_ adventure: Adventure) -> Bool {
        selectedTypes.isEmpty || adventure.types.contains { selectedTypes.contains($0) }
    }

    private func matchesDays(_ adventure: Adventure) -> Bool {
        selectedDays.isEmpty || selectedDays.contains { $0.matches(adventure.dayCount) }
    }

    private func typeBinding(_ type: AdventureType) -> Binding<Bool> {
        Binding(
            get: { selectedTypes.contains(type) },
            set: { isOn in
                if isOn {
                    selectedTypes.insert(type)
                } else {
                    selectedTypes.remove(type)
                }
            }
        )
    }

    private func dayBinding(_ option: DayFilter) -> Binding<Bool> {
        Binding(
            get: { selectedDays.contains(option) },
            set: { isOn in
                if isOn {
                    selectedDays.insert(option)
                } else {
                    selectedDays.remove(option)
                }
            }
        )
    }

    // MARK: - Actions

    private func open(_ adventure: Adventure) {
        mapModel.isEditingAdventure = false
        mapModel.select(adventure)
        mapModel.navigationPath.append(adventure)
    }

    /// The local user published this adventure, so Remove deletes it rather than a copy.
    private func ownsPublished(_ adventure: Adventure) -> Bool {
        adventure.isPublished && adventure.creator.isSignedInUser && !adventure.isCopy
    }

    /// The user's single copy of a public adventure, matched by `sourceAdventureId`.
    private func addedCopy(of adventure: Adventure) -> Adventure? {
        adventures.first {
            $0.owner.isSignedInUser && $0.sourceAdventureId == adventure.id
        }
    }

    /// Copies `adventure` once. A second add keeps the copy already in My Adventures.
    private func addCopy(of adventure: Adventure) {
        User.signedIn(in: modelContext)?.add(adventure)
    }

    private func deletePublished(_ adventure: Adventure) {
        unpin(adventure)
        modelContext.delete(adventure)
        try? modelContext.save()
    }

    private func removeAddedCopy(of adventure: Adventure) {
        guard let copy = addedCopy(of: adventure) else { return }
        unpin(copy)
        modelContext.delete(copy)
        try? modelContext.save()
    }
}

/// Shown after a swipe adds an adventure. The checkmark fills in above the message.
struct AdventureAddedPrompt: View {
    let onConfirm: () -> Void
    @State private var isChecked = false

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark")
                .font(.title.bold())
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background {
                    Circle()
                        .fill(.green)
                        .scaleEffect(isChecked ? 1 : 0.01)
                }
                .scaleEffect(isChecked ? 1 : 0.6)
                .opacity(isChecked ? 1 : 0)

            Text("Added successfully. Go start your adventure 🥾")
                .font(.body)
                .multilineTextAlignment(.center)

            Button(action: onConfirm) {
                Text("Let's go")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 16))
            .controlSize(.large)
            .tint(.green)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .presentationDetents([.height(280)])
        .presentationDragIndicator(.visible)
        .onAppear {
            withAnimation(.spring(duration: 0.5, bounce: 0.45)) {
                isChecked = true
            }
        }
    }
}

struct AdventureRemovedPrompt: View {
    let message: String
    let buttonTitle: String
    let onConfirm: () -> Void
    @State private var isShown = false

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "minus")
                .font(.title.bold())
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background {
                    Circle()
                        .fill(.red)
                        .scaleEffect(isShown ? 1 : 0.01)
                }
                .scaleEffect(isShown ? 1 : 0.6)
                .opacity(isShown ? 1 : 0)

            Text(message)
                .font(.body)
                .multilineTextAlignment(.center)

            Button(role: .destructive, action: onConfirm) {
                Text(buttonTitle)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 16))
            .controlSize(.large)
            .tint(.red)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .presentationDetents([.height(320)])
        .presentationDragIndicator(.visible)
        .onAppear {
            withAnimation(.spring(duration: 0.5, bounce: 0.45)) {
                isShown = true
            }
        }
    }
}

/// The capsule shown on Kind, Days, and the third filter menu.
struct FilterMenuLabel: View {
    let title: LocalizedStringKey
    let isActive: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .lineLimit(1)
            Image(systemName: "chevron.down")
                .font(.caption2.weight(.semibold))
        }
        .font(.subheadline.weight(isActive ? .semibold : .regular))
        .foregroundStyle(isActive ? .white : .primary)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .glassEffect(
            isActive ? .regular.tint(.blue).interactive() : .regular.interactive(),
            in: .capsule
        )
    }
}

/// A list row showing an adventure's name, brief, size, and type icons.
struct AdventureRow: View {
    let adventure: Adventure
    let imageWidth: CGFloat
    let imageHeight: CGFloat
    let font: Font
    let isEditing: Bool
    let isInDetailView: Bool
    /// Opens the adventure when the row itself is tapped. The owner chip stays its own button.
    let onSelect: (() -> Void)?

    @Environment(\.sheetPath) private var sheetPath
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var framingImage: FramingImage?

    init(
        adventure: Adventure,
        imageWidth: CGFloat = 54,
        imageHeight: CGFloat = 72,
        font: Font,
        isEditing: Bool = false,
        isInDetailView: Bool,
        onSelect: (() -> Void)? = nil
    ) {
        self.adventure = adventure
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.font = font
        self.isEditing = isEditing
        self.isInDetailView = isInDetailView
        self.onSelect = onSelect
    }

    var body: some View {
        HStack(alignment: .bottom) {
            cover
            VStack(alignment: .leading) {
                tappable(titleBlock)
                HStack(alignment: .center) {
                    tappable(typeRow)
                    Spacer(minLength: 8)
                    ownerChip
                }
                .font(font)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading) {
            Text(adventure.title)
                .font(.headline)
                .foregroundStyle(.primary)
            if let brief = adventure.subtitle {
                Text(brief).font(.subheadline).foregroundStyle(.secondary)
            } else {
                Spacer()
                    .frame(height: isInDetailView ? 40 : 25)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var typeRow: some View {
        HStack {
            Text("\(adventure.waypointCount) places · \(adventure.dayCount) days")
                .padding(.trailing)
            ForEach(adventure.types.sorted(), id: \.self) { type in
                Image(systemName: type.label.icon)
                    .foregroundStyle(type.label.color)
            }
        }
        .contentShape(Rectangle())
    }

    private var cover: some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            ZStack {
                if let data = adventure.cover, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .thumbnailStyle(width: imageWidth, height: imageHeight)
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(.systemGray5))
                        .frame(width: imageWidth, height: imageHeight)
                }

                if isEditing {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.black.opacity(0.6), .white.opacity(0.4))
                }
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(isEditing)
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
                kind: .cover,
                onCancel: { framingImage = nil },
                onChoose: { data in
                    adventure.cover = data
                    adventure.noteModification()
                    try? adventure.modelContext?.save()
                    framingImage = nil
                }
            )
        }
    }

    /// Opens the adventure when a row action exists. The owner chip stays outside this button.
    private func tappable<Content: View>(_ content: Content) -> some View {
        Group {
            if let onSelect {
                Button(action: onSelect) {
                    content
                }
                .buttonStyle(.plain)
            } else {
                content
            }
        }
    }

    /// The creator, on the same row as the type icons. Opens their public profile.
    private var ownerChip: some View {
        Button {
            sheetPath.wrappedValue.append(PublicProfile(userID: adventure.creator.persistentModelID))
        } label: {
            HStack(spacing: 4) {
                ownerAvatar
                Text(adventure.creator.nickname)
                    .lineLimit(1)
            }
            .font(.caption)
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var ownerAvatar: some View {
        if let data = adventure.creator.avatar, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 16, height: 16)
                .clipShape(Circle())
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 16, height: 16)
                .foregroundStyle(.tertiary)
        }
    }
}

#Preview {
    SearchSheet()
        .modelContainer(SampleData.shared.modelContainer)
        .environment(MapModel())
}
