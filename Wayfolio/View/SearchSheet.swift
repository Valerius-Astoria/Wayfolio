//
//  SearchSheet.swift
//  Wayfolio
//
//  Created by ZAKA on 11/22/26.
//

import SwiftUI
import PhotosUI
import SwiftData
import MapKit

/// Length buckets shared by the Search and My Adventures filters.
enum DayFilter: String, CaseIterable, Identifiable {
    case singleDay = "1 Day"
    case twoToThree = "2–3 Days"
    case fourPlus = "4+ Days"

    var id: Self { self }

    func matches(_ dayCount: Int) -> Bool {
        switch self {
        case .singleDay: dayCount == 1
        case .twoToThree: (2...3).contains(dayCount)
        case .fourPlus: dayCount >= 4
        }
    }
}

/// Lists published adventures and filters them as the user types. See `Adventure.search(query:in:)`.
///
/// Local lists adventures whose first stop is on the visible map before the rest.
/// Global keeps the search ranking and ignores the map.
struct SearchSheet: View {
    enum Scope: String, CaseIterable, Identifiable {
        case local = "Local"
        case global = "Global"

        var id: Self { self }
    }

    @Query(sort: \Adventure.name) private var adventures: [Adventure]
    
    @State private var query = ""
    @State private var selectedTypes: Set<AdventureType> = []
    @State private var selectedDays: Set<DayFilter> = []
    @State private var scope: Scope = .global
    @State private var adventurePendingRemoval: Adventure?
    /// True when Remove deletes an adventure this user published, rather than a copy they added.
    @State private var removalDeletesPublishedAdventure = false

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
                        if adventure.isPinned {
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
                            Label(adventure.isPinned ? "Unpin" : "Pin", systemImage: adventure.isPinned ? "pin.slash" : "pin")
                        }
                        .tint(adventure.isPinned ? .gray : .orange)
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
                        ContentUnavailableView(
                            "No Public Adventures",
                            systemImage: "globe",
                            description: Text("Published adventures will appear here.")
                        )
                    } else {
                        ContentUnavailableView.search
                    }
                }
            }
            .mapSheetDestinations()
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        let adventure = Adventure(
                            name: "New Adventure",
                            brief: nil,
                            intro: "",
                            owner: User.ensureLocal(in: modelContext)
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
        .alert(
            removalDeletesPublishedAdventure ? "Delete Published Adventure?" : "Remove from My Adventures?",
            isPresented: Binding(
                get: { adventurePendingRemoval != nil },
                set: { if !$0 { adventurePendingRemoval = nil } }
            )
        ) {
            Button(removalDeletesPublishedAdventure ? "Delete" : "Remove", role: .destructive) {
                if let adventure = adventurePendingRemoval {
                    if removalDeletesPublishedAdventure {
                        deletePublished(adventure)
                    } else {
                        removeAddedCopy(of: adventure)
                    }
                }
                adventurePendingRemoval = nil
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if removalDeletesPublishedAdventure {
                Text("You published “\(adventurePendingRemoval?.name ?? "this adventure")”. Removing it deletes this adventure.")
            } else {
                Text("Your copy of “\(adventurePendingRemoval?.name ?? "this adventure")” will be removed from My Adventures.")
            }
        }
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
                    FilterMenuLabel(title: "Kind", isActive: !selectedTypes.isEmpty)
                }

                Menu {
                    ForEach(DayFilter.allCases) { option in
                        Toggle(isOn: dayBinding(option)) {
                            Text(option.rawValue)
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Days", isActive: !selectedDays.isEmpty)
                }

                Menu {
                    Picker("Scope", selection: $scope) {
                        ForEach(Scope.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .menuActionDismissBehavior(.disabled)
                } label: {
                    FilterMenuLabel(
                        title: scope.rawValue,
                        isActive: scope == .local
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

    /// Published adventures matching the query, kind, and length.
    /// Pinned matches stay on top. Local then puts adventures whose first stop is inside the visible map first.
    private var visibleAdventures: [Adventure] {
        let matches = Adventure.search(query: query, in: adventures.filter(\.isPublished))
            .filter { matchesType($0) && matchesDays($0) }
        let ordered: [Adventure]
        if scope == .local {
            let region = mapModel.visibleRegion
            ordered = matches.filter { isInMapRegion($0, region: region) }
                + matches.filter { !isInMapRegion($0, region: region) }
        } else {
            ordered = matches
        }
        return ordered.filter(\.isPinned) + ordered.filter { !$0.isPinned }
    }

    /// The map cover uses this same stop, so an on-screen adventure sorts ahead of the others.
    private func isInMapRegion(_ adventure: Adventure, region: MKCoordinateRegion) -> Bool {
        guard let firstStop = adventure.orderedWaypoints.first else { return false }
        return region.contains(firstStop.coordinate)
    }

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

    private func open(_ adventure: Adventure) {
        mapModel.isEditingAdventure = false
        mapModel.select(adventure)
        mapModel.navigationPath.append(adventure)
    }

    /// The local user published this adventure, so Remove deletes it rather than a copy.
    private func ownsPublished(_ adventure: Adventure) -> Bool {
        adventure.isPublished && adventure.creator.username == User.localUsername && !adventure.isCopy
    }

    /// The user's single copy of a public adventure, matched by `sourceAdventureId`.
    private func addedCopy(of adventure: Adventure) -> Adventure? {
        adventures.first {
            $0.owner.username == User.localUsername && $0.sourceAdventureId == adventure.id
        }
    }

    /// Copies `adventure` once. A second add keeps the copy already in My Adventures.
    private func addCopy(of adventure: Adventure) {
        User.ensureLocal(in: modelContext).add(adventure)
    }

    private func deletePublished(_ adventure: Adventure) {
        modelContext.delete(adventure)
        try? modelContext.save()
    }

    private func removeAddedCopy(of adventure: Adventure) {
        guard let copy = addedCopy(of: adventure) else { return }
        modelContext.delete(copy)
        try? modelContext.save()
    }

    private func togglePin(_ adventure: Adventure) {
        adventure.isPinned.toggle()
        try? adventure.modelContext?.save()
    }
}

/// The capsule shown on Kind, Days, and the third filter menu.
struct FilterMenuLabel: View {
    let title: String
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
            Text(adventure.name)
                .font(.headline)
                .foregroundStyle(.primary)
            if let brief = adventure.brief {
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
                if let data = adventure.image, let uiImage = UIImage(data: data) {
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
                    adventure.image = data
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
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }
}

#Preview {
    SearchSheet()
        .modelContainer(SampleData.shared.modelContainer)
        .environment(MapModel())
}
