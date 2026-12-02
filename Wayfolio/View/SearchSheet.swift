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
    @State private var adventurePendingDeletion: Adventure?

    @Environment(MapModel.self) var mapModel
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        @Bindable var mapModel = mapModel
        
        NavigationStack(path: $mapModel.navigationPath) {
            List {
                ForEach(visibleAdventures) { adventure in
                    Button {
                        mapModel.isEditingAdventure = false
                        mapModel.select(adventure)
                        mapModel.navigationPath.append(adventure)
                    } label: {
                        HStack {
                            AdventureRow(adventure: adventure, font: .caption.bold(), isInDetailView: false)
                            Spacer()
                            if adventure.isPinned {
                                Image(systemName: "pin.fill")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button {
                            togglePin(adventure)
                        } label: {
                            Label(adventure.isPinned ? "Unpin" : "Pin", systemImage: adventure.isPinned ? "pin.slash" : "pin")
                        }
                        .tint(adventure.isPinned ? .gray : .orange)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if !(adventure.owner.username == User.localUsername) {
                            Button {
                                addCopy(of: adventure)
                            } label: {
                                Label("Add", systemImage: "plus")
                            }
                            .tint(.green.opacity(0.8))
                        } else {
                            Button {
                                adventurePendingDeletion = adventure
                            } label: {
                                Label("Remove", systemImage: "minus")
                            }
                            .tint(.red.opacity(0.8))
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
            "Delete Adventure?",
            isPresented: Binding(
                get: { adventurePendingDeletion != nil },
                set: { if !$0 { adventurePendingDeletion = nil } }
            )
        ) {
            Button("Delete", role: .destructive) {
                if let adventure = adventurePendingDeletion {
                    removeCopy(of: adventure)
                }
                adventurePendingDeletion = nil
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("“\(adventurePendingDeletion?.name ?? "This adventure")” will be deleted. This cannot be undone.")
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

    /// Copies `adventure` onto the local user so it can be edited independently.
    private func addCopy(of adventure: Adventure) {
        User.ensureLocal(in: modelContext).add(adventure)
    }

    private func togglePin(_ adventure: Adventure) {
        adventure.isPinned.toggle()
        try? adventure.modelContext?.save()
    }
    
    private func removeCopy(of adventure: Adventure) {
        User.ensureLocal(in: modelContext).modelContext?.delete(adventure)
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

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var framingImage: FramingImage?

    init(adventure: Adventure, imageWidth: CGFloat = 54, imageHeight: CGFloat = 72, font: Font, isEditing: Bool = false, isInDetailView: Bool) {
        self.adventure = adventure
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.font = font
        self.isEditing = isEditing
        self.isInDetailView = isInDetailView
    }

    var body: some View {
        HStack(alignment: .bottom) {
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

            VStack(alignment: .leading) {
                Text(adventure.name).font(.headline)

                if let brief = adventure.brief {
                    Text(brief).font(.subheadline).foregroundStyle(.secondary)
                } else {
                    Spacer()
                        .frame(height: isInDetailView ? 40 : 25)
                }
                HStack {
                    Text("\(adventure.routes.count) routes · \(adventure.waypointCount) places · \(adventure.dayCount) days")
                        .padding(.trailing)
                    ForEach(adventure.types.sorted(), id: \.self) { type in
                        Image(systemName: type.label.icon)
                            .foregroundStyle(type.label.color)
                    }
                }
                .font(font)
            }
        }
    }
}

#Preview {
    SearchSheet()
        .modelContainer(SampleData.shared.modelContainer)
        .environment(MapModel())
}
