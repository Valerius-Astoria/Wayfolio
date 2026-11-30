//
//  AdventureDetail.swift
//  Wayfolio
//
//  Created by ZAKA on 11/23/26.
//

import SwiftUI
import SwiftData

/// An adventure's detail page: a header with the cover, name, and size,
/// followed by its introduction, routes, and notes.
struct AdventureDetail: View {
    /// The day whose routes are listed, or `nil` for all days.
    @State private var day: Int?
    /// The days whose routes are hidden under their "Day" subtitle.
    @State private var collapsedDays: Set<Int> = []
    
    @Bindable var adventure: Adventure
    @Environment(MapModel.self) var mapModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.sheetPath) private var sheetPath
    @Environment(\.sheetStack) private var sheetStack
    private var isEditing: Bool { mapModel.isEditingAdventure }
    private var isOwnedByCurrentUser: Bool {
        adventure.owner.username == User.localUsername
    }
    
    @FocusState private var isTextFieldFocused: Bool
    @State private var publishFailureMessage: String?

    var body: some View {
        @Bindable var mapModel = mapModel
        VStack(alignment: .leading) {
            AdventureRow(adventure: adventure, imageWidth: 84, imageHeight: 112, font: .footnote, isEditing: isEditing, isInDetailView: true)
                .padding(.horizontal)

            if let publishFailureMessage {
                Text(publishFailureMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            
            List() {
                if isEditing {
                    Section() {
                        HStack {
                            Text("Title").padding(.trailing, 5)
                            TextField("", text: $adventure.name)
                                .foregroundStyle(.secondary)
                                .focused($isTextFieldFocused)
                        }
                        HStack {
                            Text("Subtitle").padding(.trailing, 5)
                            TextField("Intro", text: $adventure.brief.orEmpty, axis: .vertical)
                                .foregroundStyle(.secondary)
                                .focused($isTextFieldFocused)
                        }
                        HStack {
                            Text("Days").padding(.trailing, 5)
                            Stepper(value: dayCountBinding, in: 1...Adventure.maxDays) {
                                Text("\(adventure.dayCount)")
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 24, alignment: .leading)
                            }
                        }
                        HStack {
                            Text("Kind").padding(.trailing, 5)
                            ForEach(AdventureType.allCases, id: \.self) { type in
                                let isSelected = adventure.types.contains(type)
                                
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        if isSelected {
                                            adventure.types.removeAll { $0 == type }
                                        } else {
                                            adventure.types.append(type)
                                        }
                                    }
                                } label: {
                                    Text(type.label.name)
                                        .font(.footnote)
                                        .fontWeight(isSelected ? .semibold : .regular)
                                        .foregroundStyle(isSelected ? .white : type.label.color)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            type.label.color.opacity(isSelected ? 0.85 : 0.2),
                                            in: RoundedRectangle(cornerRadius: 10)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                Section("Introduction") {
                    if isEditing {
                        TextField("Intro", text: $adventure.intro, axis: .vertical)
                            .lineLimit(1...)
                            .focused($isTextFieldFocused)
                    } else {
                        ExpandableText(adventure.intro)
                    }
                    
                }
                Section {
                    let rows = routeListRows
                    ForEach(rows) { row in
                        routeRow(row)
                    }
                    .onDelete { offsets in
                        let doomed = offsets.compactMap { offset -> Route? in
                            guard rows.indices.contains(offset),
                                  case .route(let route) = rows[offset] else { return nil }
                            return route
                        }
                        adventure.delete(doomed)
                    }
                    .onMove { source, destination in
                        guard isEditing else { return }
                        moveRoutes(from: source, to: destination, in: rows)
                    }
                } header: {
                    HStack {
                        Text("Routes")
                        Spacer()
                        dayPicker
                    }
                }
                
                Section("Attention") {
                    ForEach($adventure.notes) { $note in
                        HStack {
                            IconMenu(selection: $note.icon, choices: Note.Symbol.allCases)
                                .padding(.trailing, 5)
                                .foregroundStyle(.blue)
                                .disabled(!isEditing)

                            if isEditing {
                                TextField("", text: $note.body, axis: .vertical)
                            } else {
                                Text(note.body)
                            }
                            
                        }
                        .listRowBackground(Color.clear)
                    }
                    .onDelete(perform: adventure.deleteNotes(at:))
                    .onMove { source, destination in
                        guard isEditing else { return }
                        adventure.moveNotes(from: source, to: destination)
                    }
                    if isEditing {
                        Button {
                            let order = (adventure.notes.map(\.order).max() ?? -1) + 1
                            adventure.notes.append(
                                Note(order: order, icon: Note.Symbol.others.rawValue, body: "New Attention")
                            )
                            try? adventure.modelContext?.save()
                        } label: {
                            AddRow("Add a note")
                        }
                        .deleteDisabled(true)
                        .moveDisabled(true)
                    }
                }
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                if isOwnedByCurrentUser {
                    if mapModel.isDraft(adventure) && isEditing {
                        Button("Done", action: submitDraft)
                    } else {
                        EditButton()
                    }
                    
                    AdventurePublishButton(adventure: adventure, failureMessage: $publishFailureMessage)
                    
                } else {
                    Button("Add", systemImage: "plus") {
                        let copy = User.ensureLocal(in: modelContext).add(adventure)
                        mapModel.select(copy)
                        var path = sheetPath.wrappedValue
                        path.removeLast()
                        path.append(copy)
                        sheetPath.wrappedValue = path
                    }
                    
                }
            }
            
        }
        .environment(\.editMode, $mapModel.adventureEditMode)
        .onAppear { adventure.ensureDayCountCoversRoutes() }
        .onChange(of: adventure.dayCount) { _, newCount in
            if let day, day > newCount { self.day = nil }
        }
        .onChange(of: isEditing) { _, editing in
            if !editing, let day, !occupiedDays.contains(day) {
                self.day = nil
            }
        }
        .animation(.easeInOut(duration: 0.25), value: publishFailureMessage)
    }

    private func submitDraft() {
        mapModel.commitDraft(adventure)
        mapModel.isEditingAdventure = false
        try? adventure.modelContext?.save()
    }

    private var dayCountBinding: Binding<Int> {
        Binding(
            get: { adventure.dayCount },
            set: { adventure.setDayCount($0) }
        )
    }

    /// Days that currently have at least one route, in order.
    private var occupiedDays: [Int] {
        Set(adventure.routes.map(\.day)).sorted()
    }

    /// Every planned day, from 1 through `dayCount`.
    private var allDays: [Int] {
        Array(1...max(adventure.dayCount, 1))
    }

    /// The day picked in `dayPicker`, or every day that should be listed.
    ///
    /// Browse mode hides empty days. Edit mode lists every planned day so routes can be moved onto them.
    private var visibleDays: [Int] {
        if let day { return [day] }
        return isEditing ? allDays : occupiedDays
    }

    /// The routes on `day`, sorted by `order`.
    private func routes(on day: Int) -> [Route] {
        adventure.routes(on: day)
    }

    /// Reorders routes and can move them onto another day, based on where they land among the list rows.
    private func moveRoutes(from source: IndexSet, to destination: Int, in rows: [RouteListRow]) {
        var rows = rows
        let moved = source.sorted().compactMap { index -> Route? in
            guard rows.indices.contains(index), case .route(let route) = rows[index] else { return nil }
            return route
        }
        guard !moved.isEmpty else { return }

        for index in source.sorted(by: >) {
            guard rows.indices.contains(index), case .route = rows[index] else { continue }
            rows.remove(at: index)
        }
        let insertion = min(destination - source.count(where: { $0 < destination }), rows.count)
        rows.insert(contentsOf: moved.map(RouteListRow.route), at: insertion)

        var currentDay = visibleDays.first ?? 1
        var nextOrder: [Int: Int] = [:]
        for row in rows {
            switch row {
            case .header(let dayNumber):
                currentDay = dayNumber
            case .route(let route):
                route.day = currentDay
                let order = nextOrder[currentDay, default: 0]
                route.order = order
                nextOrder[currentDay] = order + 1
            case .add:
                break
            }
        }
        for route in moved {
            collapsedDays.remove(route.day)
        }
        try? adventure.modelContext?.save()
    }

    /// Headers, routes, and add rows for the Routes section, in list order.
    private var routeListRows: [RouteListRow] {
        visibleDays.flatMap { dayNumber -> [RouteListRow] in
            var rows: [RouteListRow] = [.header(dayNumber)]
            guard !collapsedDays.contains(dayNumber) else { return rows }
            rows.append(contentsOf: routes(on: dayNumber).map(RouteListRow.route))
            if isEditing {
                rows.append(.add(dayNumber))
            }
            return rows
        }
    }

    @ViewBuilder
    private func routeRow(_ row: RouteListRow) -> some View {
        switch row {
        case .header(let dayNumber):
            dayHeader(dayNumber)
                .deleteDisabled(true)
                .moveDisabled(true)
        case .route(let route):
            if isEditing {
                RouteRow(route: route)
                    .routeListRow()
            } else {
                Button {
                    mapModel.select(route)
                    mapModel.isEditingRoute = false
                    sheetPath.wrappedValue.append(route)
                } label: {
                    RouteRow(route: route)
                }
                .buttonStyle(.plain)
                .routeListRow()
            }
        case .add(let dayNumber):
            Button {
                let route = adventure.addRoute(on: dayNumber)
                mapModel.select(route)
                mapModel.isEditingRoute = true
                mapModel.sheetDetent = .large
                sheetPath.wrappedValue.append(route)
                mapModel.beginDraft(route, depth: sheetPath.wrappedValue.count, stack: sheetStack)
            } label: {
                AddRow("Add a route")
            }
            .deleteDisabled(true)
            .moveDisabled(true)
        }
    }

    /// A "Day" subtitle that shows or hides the routes on `day`.
    private func dayHeader(_ day: Int) -> some View {
        let isExpanded = !collapsedDays.contains(day)
        return Button {
            withAnimation {
                if isExpanded {
                    collapsedDays.insert(day)
                } else {
                    collapsedDays.remove(day)
                }
            }
        } label: {
            HStack {
                Text("Day \(day)")
                    .font(.subheadline.bold())
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
    }

    /// A menu that filters the routes to one day, or shows all of them.
    private var dayPicker: some View {
        Menu {
            Picker("Day", selection: $day) {
                Text("All Days").tag(Int?.none)
                ForEach(isEditing ? allDays : occupiedDays, id: \.self) { day in
                    Text("Day \(day)").tag(Int?.some(day))
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(day.map { "Day \($0)" } ?? "All Days")
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9))
            }
            .font(.caption)
            .textCase(nil)
        }
    }
}

/// A row in the Routes section: a day subtitle, a route, or the add control for that day.
private enum RouteListRow: Identifiable {
    case header(Int)
    case route(Route)
    case add(Int)

    var id: String {
        switch self {
        case .header(let day): "header-\(day)"
        case .route(let route): "route-\(ObjectIdentifier(route))"
        case .add(let day): "add-\(day)"
        }
    }
}

private extension View {
    func routeListRow() -> some View {
        listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
            .listRowBackground(Color.clear)
    }
}

/// A card showing a route's name, time span, brief, and how many of its waypoints are checked.
struct RouteRow: View {
    let route: Route
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                HStack {
                    Text(route.name).font(.headline)
                    Text("(\(route.schedule.display()))").font(.subheadline)
                }
                if let brief = route.brief {
                    Text(brief).font(.subheadline)
                }
            }
            Spacer()
            Text("\(route.waypoints.count { $0.isChecked }) / \(route.waypoints.count)")
                .font(.footnote)
            
            Image(systemName: "chevron.right")
                .foregroundStyle(.gray)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 2)
        )
    }
}

/// The label for a "+ Add …" row at the end of a list section in edit mode.
/// Wrap it in a `Button` so the row isn't a button inside a button.
struct AddRow: View {
    var title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Label(title, systemImage: "plus.circle.fill")
            .listRowBackground(Color.clear)
    }
}

/// A menu for picking an icon, labeled with the current symbol.
struct IconMenu<Choice: IconPickable>: View {
    @Binding var selection: String
    let choices: [Choice]

    var body: some View {
        Menu {
            Picker("Icon", selection: $selection) {
                ForEach(choices) { choice in
                    Label(choice.title, systemImage: choice.iconName)
                        .tag(choice.iconName)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Image(systemName: selection)
        }
        .accessibilityLabel("Icon")
        .accessibilityValue(choices.first { $0.iconName == selection }?.title ?? selection)
    }
}

#Preview {
    NavigationStack {
        AdventureDetail(adventure: Adventure.createSampleAdventure())
    }
    .environment(MapModel())
}
