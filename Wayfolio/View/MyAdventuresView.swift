//
//  MyAdventuresView.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import SwiftUI
import SwiftData

/// How My Adventures sorts its list. The first tap uses the forward order.
enum AdventureOrder: String, CaseIterable, Identifiable {
    case alphabetical = "Alphabetically"
    case added = "Added Date"
    case modified = "Modified Date"

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .alphabetical: "Alphabetically"
        case .added: "Added Date"
        case .modified: "Modified Date"
        }
    }
}

/// Published or private, used only to filter My Adventures.
private enum PublicationFilter: Hashable, CaseIterable, Identifiable {
    case published, unpublished

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .published: "Published"
        case .unpublished: "Private"
        }
    }

    func matches(_ isPublished: Bool) -> Bool {
        switch self {
        case .published: isPublished
        case .unpublished: !isPublished
        }
    }
}

/// One selected sort. Earlier choices win; later choices break ties.
private struct OrderChoice: Equatable {
    var key: AdventureOrder
    var reversed: Bool
}

/// Adventures owned by `user`: search, open, create, and delete.
struct MyAdventuresView: View {
    @Bindable var user: User
    @Environment(MapModel.self) private var mapModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.sheetPath) private var sheetPath
    @Environment(\.sheetStack) private var sheetStack
    @State private var query = ""
    /// Sort keys in the order they were chosen. The first key is the primary order.
    @State private var orders: [OrderChoice] = []
    @State private var selectedPublication: Set<PublicationFilter> = []
    @State private var selectedStatuses: Set<Status> = []
    @State private var pendingDeletion: [Adventure] = []

    private var adventures: [Adventure] {
        let matches = Adventure.search(query: query, in: user.myAdventures)
            .filter { matchesPublication($0) && matchesStatus($0) }
        return sorted(matches)
    }

    private var hasActiveFilters: Bool {
        !selectedPublication.isEmpty || !selectedStatuses.isEmpty
    }

    var body: some View {
        List {
            ForEach(adventures) { adventure in
                HStack(spacing: 8) {
                    AdventureRow(
                        adventure: adventure,
                        font: .caption.bold(),
                        isInDetailView: false,
                        onSelect: { open(adventure) }
                    )
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .onTapGesture { open(adventure) }
                }
            }
            .onDelete(perform: delete)
        }
        .listStyle(.plain)
        .safeAreaInset(edge: .top, spacing: 0) {
            if mapModel.sheetDetent != .fraction(0.15) {
                filterBar
            }
        }
        .overlay {
            if adventures.isEmpty {
                if query.isEmpty && !hasActiveFilters {
                    ContentUnavailableView(
                        "No Adventures",
                        systemImage: "map",
                        description: Text("Adventures you create or add appear here. Tap New Adventure to start one.")
                    )
                } else {
                    ContentUnavailableView.search
                }
            }
        }
        .navigationTitle("My Adventures")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search adventures"
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("New Adventure", systemImage: "plus", action: createAdventure)
            }
        }
        .sheet(isPresented: Binding(
            get: { !pendingDeletion.isEmpty },
            set: { if !$0 { pendingDeletion = [] } }
        )) {
            AdventureRemovedPrompt(
                message: pendingDeletion.count == 1
                    ? String(appLocalized: "“\(pendingDeletion.first?.title ?? String(appLocalized: "This adventure"))” and its routes, places, and clues will be permanently deleted. This cannot be undone.")
                    : String(appLocalized: "These adventures, including their routes, places, and clues, will be permanently deleted. This cannot be undone."),
                buttonTitle: String(appLocalized: "Delete"),
                onConfirm: {
                    let doomed = pendingDeletion
                    pendingDeletion = []
                    delete(doomed)
                }
            )
        }
    }

    private var filterBar: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                Menu {
                    ForEach(AdventureOrder.allCases) { option in
                        Button {
                            cycle(option)
                        } label: {
                            if let reversed = orders.first(where: { $0.key == option })?.reversed {
                                Label(option.title, systemImage: reversed ? "arrow.down" : "arrow.up")
                            } else {
                                Text(option.title)
                            }
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Order", isActive: !orders.isEmpty)
                }

                Menu {
                    ForEach(PublicationFilter.allCases) { filter in
                        Toggle(isOn: publicationBinding(filter)) {
                            Text(filter.title)
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Privacy", isActive: !selectedPublication.isEmpty)
                }

                Menu {
                    ForEach(Status.allCases, id: \.self) { status in
                        Toggle(isOn: statusBinding(status)) {
                            Text(status.title)
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Status", isActive: !selectedStatuses.isEmpty)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private func matchesPublication(_ adventure: Adventure) -> Bool {
        selectedPublication.isEmpty || selectedPublication.contains { $0.matches(adventure.isPublished) }
    }

    private func matchesStatus(_ adventure: Adventure) -> Bool {
        selectedStatuses.isEmpty || selectedStatuses.contains(adventure.status)
    }

    private func cycle(_ option: AdventureOrder) {
        if let index = orders.firstIndex(where: { $0.key == option }) {
            if orders[index].reversed {
                orders.remove(at: index)
            } else {
                orders[index].reversed = true
            }
        } else {
            orders.append(OrderChoice(key: option, reversed: false))
        }
    }

    private func sorted(_ matches: [Adventure]) -> [Adventure] {
        guard !orders.isEmpty else { return matches }
        return matches.sorted { lhs, rhs in
            for choice in orders {
                let comparison = directed(compare(lhs, rhs, by: choice.key), reversed: choice.reversed)
                if comparison == .orderedAscending { return true }
                if comparison == .orderedDescending { return false }
            }
            return false
        }
    }

    private func directed(_ comparison: ComparisonResult, reversed: Bool) -> ComparisonResult {
        guard reversed else { return comparison }
        switch comparison {
        case .orderedAscending: return .orderedDescending
        case .orderedDescending: return .orderedAscending
        default: return .orderedSame
        }
    }

    private func compare(_ lhs: Adventure, _ rhs: Adventure, by order: AdventureOrder) -> ComparisonResult {
        switch order {
        case .alphabetical:
            lhs.title.localizedStandardCompare(rhs.title)
        case .added:
            lhs.addedAt.compare(rhs.addedAt)
        case .modified:
            lhs.updatedAt.compare(rhs.updatedAt)
        }
    }

    private func publicationBinding(_ filter: PublicationFilter) -> Binding<Bool> {
        Binding(
            get: { selectedPublication.contains(filter) },
            set: { isOn in
                if isOn { selectedPublication.insert(filter) } else { selectedPublication.remove(filter) }
            }
        )
    }

    private func statusBinding(_ status: Status) -> Binding<Bool> {
        Binding(
            get: { selectedStatuses.contains(status) },
            set: { isOn in
                if isOn { selectedStatuses.insert(status) } else { selectedStatuses.remove(status) }
            }
        )
    }

    private func open(_ adventure: Adventure) {
        mapModel.isEditingAdventure = false
        mapModel.select(adventure)
        sheetPath.wrappedValue.append(adventure)
    }

    private func createAdventure() {
        let adventure = Adventure(
            title: String(appLocalized: "New Adventure"),
            subtitle: nil,
            intro: "",
            owner: user,
            creator: user
        )
        modelContext.insert(adventure)
        try? modelContext.save()
        mapModel.select(adventure)
        mapModel.isEditingAdventure = true
        mapModel.sheetDetent = .large
        sheetPath.wrappedValue.append(adventure)
        mapModel.beginDraft(adventure, depth: sheetPath.wrappedValue.count, stack: sheetStack)
    }

    private func delete(at offsets: IndexSet) {
        pendingDeletion = offsets.map { adventures[$0] }
    }

    private func delete(_ doomed: [Adventure]) {
        for adventure in doomed {
            if mapModel.selectedAdventure?.persistentModelID == adventure.persistentModelID {
                mapModel.selectedAdventure = nil
                mapModel.selectedRoute = nil
                mapModel.selectedWaypoint = nil
            }
            adventure.tombstone()
        }
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        MyAdventuresView(user: User.ensureLocal(in: SampleData.shared.modelContainer.mainContext))
    }
    .modelContainer(SampleData.shared.modelContainer)
    .environment(MapModel())
}
