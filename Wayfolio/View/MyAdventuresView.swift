//
//  MyAdventuresView.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import SwiftUI
import SwiftData

/// Adventures owned by `user`: search, open, create, and delete.
struct MyAdventuresView: View {
    @Bindable var user: User
    @Environment(MapModel.self) private var mapModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.sheetPath) private var sheetPath
    @Environment(\.sheetStack) private var sheetStack
    @State private var query = ""

    private var adventures: [Adventure] {
        Adventure.search(query: query, in: user.myAdventures)
    }

    var body: some View {
        List {
            ForEach(adventures) { adventure in
                Button {
                    open(adventure)
                } label: {
                    HStack {
                        AdventureRow(adventure: adventure, font: .caption.bold(), isInDetailView: false)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .onDelete(perform: delete)
        }
        .listStyle(.plain)
        .overlay {
            if adventures.isEmpty {
                if query.isEmpty {
                    ContentUnavailableView(
                        "No Adventures",
                        systemImage: "map",
                        description: Text("Create an adventure to start planning.")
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
    }

    private func open(_ adventure: Adventure) {
        mapModel.isEditingAdventure = false
        mapModel.select(adventure)
        sheetPath.wrappedValue.append(adventure)
    }

    private func createAdventure() {
        let adventure = Adventure(
            name: "New Adventure",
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
        let doomed = offsets.map { adventures[$0] }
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
