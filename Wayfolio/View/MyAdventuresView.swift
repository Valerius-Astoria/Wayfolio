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
    @State private var selectedPrivacy: Set<Privacy> = []
    @State private var selectedStatuses: Set<Status> = []
    @State private var pendingDeletion: [Adventure] = []

    private var adventures: [Adventure] {
        let matches = Adventure.search(query: query, in: user.myAdventures)
            .filter { matchesPrivacy($0) && matchesStatus($0) }
        let sorted = sorted(matches)
        return sorted.filter(\.isPinned) + sorted.filter { !$0.isPinned }
    }

    private var hasActiveFilters: Bool {
        !selectedPrivacy.isEmpty || !selectedStatuses.isEmpty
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
                        adventure.isPinned.toggle()
                        try? adventure.modelContext?.save()
                    } label: {
                        Label(adventure.isPinned ? String(localized: "Unpin") : String(localized: "Pin"), systemImage: adventure.isPinned ? "pin.slash" : "pin")
                    }
                    .tint(adventure.isPinned ? .gray : .orange)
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
                    ? String(localized: "“\(pendingDeletion.first?.name ?? String(localized: "This adventure"))” and its routes, places, and clues will be permanently deleted. This cannot be undone.")
                    : String(localized: "These adventures, including their routes, places, and clues, will be permanently deleted. This cannot be undone."),
                buttonTitle: String(localized: "Delete"),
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
                    ForEach([Privacy.isPublished, .isPrivate], id: \.self) { privacy in
                        Toggle(isOn: privacyBinding(privacy)) {
                            Text(privacy.title)
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Privacy", isActive: !selectedPrivacy.isEmpty)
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

    private func matchesPrivacy(_ adventure: Adventure) -> Bool {
        selectedPrivacy.isEmpty || selectedPrivacy.contains(adventure.privacy)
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
            lhs.name.localizedStandardCompare(rhs.name)
        case .added:
            lhs.addedAt.compare(rhs.addedAt)
        case .modified:
            lhs.modifiedAt.compare(rhs.modifiedAt)
        }
    }

    private func privacyBinding(_ privacy: Privacy) -> Binding<Bool> {
        Binding(
            get: { selectedPrivacy.contains(privacy) },
            set: { isOn in
                if isOn { selectedPrivacy.insert(privacy) } else { selectedPrivacy.remove(privacy) }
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
            name: String(localized: "New Adventure"),
            brief: nil,
            intro: "",
            owner: user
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
            modelContext.delete(adventure)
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
