//
//  AuthorAdventuresView.swift
//  Wayfolio
//

import SwiftData
import SwiftUI

/// Opens the searchable list of one author's adventures.
struct AuthorAdventuresPage: Hashable {
    let userID: PersistentIdentifier
}

/// Published adventures by one author, with the same kind and length filters as Search.
/// Added shows copies the visitor already keeps. All shows the author's published originals.
struct AuthorAdventuresView: View {
    @Bindable var author: User

    enum Membership: String, CaseIterable, Identifiable {
        case added = "Added"
        case all = "All"

        var id: Self { self }
    }

    @State private var query = ""
    @State private var selectedTypes: Set<AdventureType> = []
    @State private var selectedDays: Set<DayFilter> = []
    @State private var membership: Membership = .all

    @Environment(MapModel.self) private var mapModel
    @Environment(\.sheetPath) private var sheetPath

    private var adventures: [Adventure] {
        switch membership {
        case .added:
            author.createdAdventures.filter {
                $0.isCopy && $0.owner.username == User.localUsername
            }
        case .all:
            author.createdAdventures.filter { $0.isPublished && !$0.isCopy }
        }
    }

    private var visibleAdventures: [Adventure] {
        Adventure.search(query: query, in: adventures)
            .filter { matchesType($0) && matchesDays($0) }
    }

    private var hasActiveFilters: Bool {
        !selectedTypes.isEmpty || !selectedDays.isEmpty
    }

    var body: some View {
        List {
            ForEach(visibleAdventures) { adventure in
                AdventureRow(
                    adventure: adventure,
                    font: .caption.bold(),
                    isInDetailView: false,
                    onSelect: { open(adventure) }
                )
            }
        }
        .listStyle(.plain)
        .navigationTitle("Published Adventures")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search adventures")
        .safeAreaInset(edge: .top, spacing: 0) {
            if mapModel.sheetDetent != .fraction(0.15) {
                filterBar
            }
        }
        .overlay {
            if visibleAdventures.isEmpty {
                if query.isEmpty && !hasActiveFilters {
                    ContentUnavailableView(
                        membership == .added ? "No Added Adventures" : "No Published Adventures",
                        systemImage: "map",
                        description: Text(membership == .added
                            ? "Adventures you have added from this author appear here."
                            : "This author has not published any adventures yet.")
                    )
                } else {
                    ContentUnavailableView.search
                }
            }
        }
    }

    private var filterBar: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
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
                            Text(option.rawValue)
                        }
                        .menuActionDismissBehavior(.disabled)
                    }
                } label: {
                    FilterMenuLabel(title: "Days", isActive: !selectedDays.isEmpty)
                }

                Menu {
                    Picker("Membership", selection: $membership) {
                        ForEach(Membership.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .menuActionDismissBehavior(.disabled)
                } label: {
                    FilterMenuLabel(title: membership.rawValue, isActive: membership == .added)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private func open(_ adventure: Adventure) {
        mapModel.isEditingAdventure = false
        mapModel.select(adventure)
        sheetPath.wrappedValue.append(adventure)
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
                if isOn { selectedTypes.insert(type) } else { selectedTypes.remove(type) }
            }
        )
    }

    private func dayBinding(_ option: DayFilter) -> Binding<Bool> {
        Binding(
            get: { selectedDays.contains(option) },
            set: { isOn in
                if isOn { selectedDays.insert(option) } else { selectedDays.remove(option) }
            }
        )
    }
}

struct AuthorAdventuresDestination: View {
    let userID: PersistentIdentifier
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        if let author = modelContext.model(for: userID) as? User {
            AuthorAdventuresView(author: author)
        } else {
            ContentUnavailableView("Profile Unavailable", systemImage: "person.crop.circle.badge.questionmark", description: Text("This profile could not be opened."))
        }
    }
}
