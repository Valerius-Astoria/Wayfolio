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
    private var isEditing: Bool { adventure.canEdit && mapModel.isEditingAdventure }
    /// Hidden while editing, while the sheet rests at the bottom, and until this user has the adventure.
    private var showsProgressButton: Bool {
        !isEditing && mapModel.sheetDetent != .fraction(0.15) && progressAdventure != nil
    }
    /// The record progress is stored on: this adventure when the user holds it, otherwise their added copy.
    private var progressAdventure: Adventure? {
        if isOwnedByCurrentUser { return adventure }
        return User.signedIn(in: modelContext)?.copy(of: adventure)
    }
    private var isOwnedByCurrentUser: Bool {
        adventure.owner.isSignedInUser
    }
    
    @FocusState private var isTextFieldFocused: Bool
    @State private var showsPublishRestriction = false
    /// Set by the confirmation sheet, then shown once that sheet has closed.
    @State private var publishWasBlocked = false
    @State private var isConfirmingPublish = false
    /// Path length while this page is visible, so a push doesn't look like Back.
    @State private var stackDepthAtAppear = 0
    private static let continueTapWindow: TimeInterval = 0.2
    private static let continueHoldDuration: TimeInterval = 1
    @GestureState private var isPressingContinue = false
    @State private var continuePressBegan = Date.now
    @State private var isConfirmingEnd = false
    @State private var isConfirmingComplete = false
    @State private var isConfirmingRestart = false
    @State private var isConfirmingRemoval = false
    @State private var removalName = ""
    @State private var showsAddedPrompt = false
    @State private var pendingAddedCopy: Adventure?
    /// Set when this page itself is the copy being removed, so deletion waits until the page has left.
    @State private var pendingRemovalID: PersistentIdentifier?
    /// True once a press has lasted past the tap window and now ends the adventure.
    @State private var showsEndLabel = false
    @State private var endHoldFeedback = 0
    @State private var continuePressID = 0

    var body: some View {
        @Bindable var mapModel = mapModel
        VStack(alignment: .leading) {
            AdventureRow(adventure: adventure, imageWidth: 84, imageHeight: 112, font: .footnote, isEditing: isEditing, isInDetailView: true)
                .padding(.horizontal)

            List() {
                if isEditing {
                    Section() {
                        HStack {
                            Text("Title").padding(.trailing, 5)
                            TextField("", text: $adventure.title)
                                .foregroundStyle(.secondary)
                                .focused($isTextFieldFocused)
                        }
                        HStack {
                            Text("Subtitle").padding(.trailing, 5)
                            TextField("Subtitle", text: $adventure.subtitle.orEmpty, axis: .vertical)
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
                        kindPicker
                    }
                }
                Section("Introduction") {
                    if isEditing {
                        TextField("Introduction", text: $adventure.intro, axis: .vertical)
                            .lineLimit(1...)
                            .focused($isTextFieldFocused)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            if !adventure.introBody.isEmpty {
                                ExpandableText(adventure.introBody)
                            }
                            if !adventure.tags.isEmpty {
                                Text(adventure.tags.map { "#\($0)" }.joined(separator: " "))
                                    .font(.subheadline)
                                    .foregroundStyle(Color.gray)
                            }
                        }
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
                
                Section("Notes") {
                    ForEach($adventure.advisories) { $note in
                        HStack {
                            IconMenu(selection: $note.icon, choices: Advisory.Symbol.allCases)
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
                    .onDelete(perform: adventure.deleteAdvisories(at:))
                    .onMove { source, destination in
                        guard isEditing else { return }
                        adventure.moveNotes(from: source, to: destination)
                    }
                    if isEditing {
                        Button {
                            let order = (adventure.advisories.map(\.order).max() ?? -1) + 1
                            adventure.advisories.append(
                                Advisory(order: order, icon: Advisory.Symbol.others.rawValue, body: String(appLocalized: "New note"))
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
            .safeAreaInset(edge: .bottom) {
                if showsProgressButton, let playing = progressAdventure {
                    switch playing.status {
                    case .started:
                        continueButton
                    case .ended, .completed:
                        progressButton("Restart", systemImage: "arrow.counterclockwise") { isConfirmingRestart = true }
                    case .notStarted:
                        if playing.waypointCount > 0 {
                            progressButton("Start", systemImage: "play.fill", action: startAdventure)
                        }
                    }
                }
            }
            .toolbar {
                if adventure.canEdit {
                    ToolbarItem(placement: .topBarTrailing) {
                        if mapModel.isDraft(adventure) && isEditing {
                            Button("Done", action: submitDraft)
                        } else {
                            EditButton()
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        AdventurePublishButton(
                            adventure: adventure,
                            isConfirming: $isConfirmingPublish
                        )
                        .disabled(isEditing)
                    }
                } else if addedCopy != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            removalName = addedCopy?.title ?? adventure.title
                            isConfirmingRemoval = true
                        } label: {
                            Image(systemName: "minus")
                        }
                        .accessibilityLabel("Remove from My Adventures")
                    }
                } else if !isOwnedByCurrentUser {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Add", systemImage: "plus") {
                            guard let copy = User.signedIn(in: modelContext)?.add(adventure) else { return }
                            pendingAddedCopy = copy
                            showsAddedPrompt = true
                        }
                    }
                }
            }
            
        }
        .environment(\.editMode, $mapModel.adventureEditMode)
    
        .sheet(isPresented: $isConfirmingPublish, onDismiss: {
            guard publishWasBlocked else { return }
            publishWasBlocked = false
            showsPublishRestriction = true
        }) {
            AdventurePublishConfirmation(
                adventure: adventure,
                publishWasBlocked: $publishWasBlocked,
                isConfirming: $isConfirmingPublish
            )
        }
        .alert("Not Ready to Publish", isPresented: $showsPublishRestriction) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Add a title, an introduction, a cover, a type, and at least one route. Each route needs at least two places.")
        }
        .sheet(isPresented: $showsAddedPrompt, onDismiss: { pendingAddedCopy = nil }) {
            AdventureAddedPrompt {
                let copy = pendingAddedCopy
                showsAddedPrompt = false
                guard let copy else { return }
                mapModel.select(copy)
                mapModel.isEditingAdventure = false
                var path = sheetPath.wrappedValue
                if !path.isEmpty { path.removeLast() }
                path.append(copy)
                sheetPath.wrappedValue = path
            }
        }
        .sheet(isPresented: $isConfirmingRemoval) {
            AdventureRemovedPrompt(
                message: String(appLocalized: "“\(removalName)” will be removed from My Adventures, including your progress on this copy. The published original stays available in Search."),
                buttonTitle: String(appLocalized: "Remove"),
                onConfirm: {
                    isConfirmingRemoval = false
                    removeAddedCopy()
                }
            )
        }
        .alert("End Adventure?", isPresented: $isConfirmingEnd) {
            Button("End", role: .destructive, action: endAdventure)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This ends the adventure before every place is checked in. You can restart later, which clears your check-ins and clue progress.")
        }
        .alert("Restart Adventure?", isPresented: $isConfirmingRestart) {
            Button("Restart", role: .destructive, action: restartAdventure)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears your check-ins and clue progress, then starts again from the first place.")
        }
        .alert("Complete Adventure?", isPresented: $isConfirmingComplete) {
            Button("Complete", action: completeAdventure)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Every place is checked in. Completing marks the adventure as finished. Restarting later clears your check-ins and clue progress.")
        }
        .onAppear {
            adventure.ensureDayCountCoversRoutes()
            stackDepthAtAppear = sheetPath.wrappedValue.count
        }
        .onChange(of: adventure.title) { _, _ in adventure.noteModification() }
        .onChange(of: adventure.intro) { _, _ in
            adventure.noteModification()
        }
        .onChange(of: adventure.subtitle) { _, _ in adventure.noteModification() }
        .onDisappear {
            let depth = stackDepthAtAppear
            let removalID = pendingRemovalID
            guard depth > 0, sheetPath.wrappedValue.count < depth else { return }
            let draftID = mapModel.isDraft(adventure) ? adventure.persistentModelID : nil
            let context = modelContext
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(400))
                if let removalID, let doomed = context.model(for: removalID) as? Adventure {
                    doomed.tombstone()
                    try? context.save()
                }
                if sheetPath.wrappedValue.count < depth {
                    mapModel.isEditingAdventure = false
                }
                if let draftID {
                    mapModel.discardDraft(id: draftID, in: context)
                }
            }
        }
        .onChange(of: adventure.dayCount) { _, newCount in
            if let day, day > newCount { self.day = nil }
        }
        .onChange(of: isEditing) { _, editing in
            if !editing, let day, !occupiedDays.contains(day) {
                self.day = nil
            }
        }
        .animation(.easeInOut(duration: 0.2), value: adventure.status)
        
    }

    private func progressButton(
        _ title: LocalizedStringKey,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .padding(.horizontal, 32)
                .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    /// A tap opens the next stop. Holding finishes the adventure: complete when every stop is checked, otherwise end it.
    private var continueButton: some View {
        let finishes = progressAdventure?.areAllWaypointsChecked ?? false
        return Label(
            continueTitle(finishes: finishes),
            systemImage: showsEndLabel ? (finishes ? "checkmark" : "stop.fill") : "arrow.forward"
        )
            .font(.headline)
            .padding(.horizontal, 32)
            .padding(.vertical, 14)
            .background {
                Rectangle()
                    .fill((finishes ? Color.green : Color.red).opacity(0.5))
                    .scaleEffect(x: isPressingContinue ? 1 : 0, y: 1, anchor: .leading)
                    .animation(
                        isPressingContinue
                            ? .linear(duration: Self.continueHoldDuration - Self.continueTapWindow)
                                .delay(Self.continueTapWindow)
                            : nil,
                        value: isPressingContinue
                    )
                    .clipShape(.capsule)
            }
            .glassEffect(.regular.interactive(), in: .capsule)
            .contentShape(.capsule)
            .scaleEffect(isPressingContinue ? 0.96 : 1)
            .animation(.easeInOut(duration: 0.15), value: showsEndLabel)
            .gesture(continuePress)
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
            .sensoryFeedback(.impact(weight: .medium), trigger: endHoldFeedback)
            .onChange(of: isPressingContinue) { _, pressing in
                if pressing {
                    armEndLabel()
                } else {
                    continuePressID += 1
                    showsEndLabel = false
                }
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(continueHint(finishes: finishes))
            .accessibilityAction(.default, continueAdventure)
            .accessibilityAction(named: finishes ? Text("Complete Adventure") : Text("End Adventure")) {
                if finishes {
                    isConfirmingComplete = true
                } else {
                    isConfirmingEnd = true
                }
            }
    }

    private func continueTitle(finishes: Bool) -> LocalizedStringKey {
        if showsEndLabel {
            finishes ? "Complete" : "End"
        } else {
            "Continue"
        }
    }

    private func dayExpansionLabel(_ isExpanded: Bool) -> LocalizedStringKey {
        isExpanded ? "Expanded" : "Collapsed"
    }

    private func continueHint(finishes: Bool) -> LocalizedStringKey {
        finishes
            ? "Hold for one second to complete the adventure"
            : "Hold for one second to end the adventure"
    }

    /// After the tap window, a continued press is a hold: show End and vibrate once.
    private func armEndLabel() {
        continuePressID += 1
        let pressID = continuePressID
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(Self.continueTapWindow))
            guard pressID == continuePressID, isPressingContinue else { return }
            showsEndLabel = true
            endHoldFeedback += 1
        }
    }

    private var continuePress: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isPressingContinue) { value, isPressing, _ in
                if !isPressing {
                    continuePressBegan = value.time
                    isPressing = true
                }
            }
            .onEnded { value in
                let moved = hypot(value.translation.width, value.translation.height)
                guard moved < 24 else { return }
                let duration = value.time.timeIntervalSince(continuePressBegan)
                if duration >= Self.continueHoldDuration {
                    if progressAdventure?.areAllWaypointsChecked == true {
                        isConfirmingComplete = true
                    } else {
                        isConfirmingEnd = true
                    }
                } else if duration < Self.continueTapWindow {
                    continueAdventure()
                }
            }
    }

    /// The copy to remove: this page when it is one, otherwise the copy of the original on screen.
    private var addedCopy: Adventure? {
        if adventure.isCopy, isOwnedByCurrentUser { return adventure }
        return User.signedIn(in: modelContext)?.copy(of: adventure)
    }

    /// Deletes the added copy after this page has stopped reading it.
    /// Leaves a published original in Search.
    private func removeAddedCopy() {
        guard let copy = addedCopy else { return }
        let removingThisPage = copy.persistentModelID == adventure.persistentModelID
        let copyID = copy.persistentModelID
        if removingThisPage, !sheetPath.wrappedValue.isEmpty {
            pendingRemovalID = copyID
            sheetPath.wrappedValue.removeLast()
            return
        }
        let context = modelContext
        Task { @MainActor in
            guard let doomed = context.model(for: copyID) as? Adventure else { return }
            doomed.tombstone()
            try? context.save()
        }
    }

    /// Uses the added copy when this page is still the public original.
    private func adventureForPlay() -> Adventure? {
        guard let playing = progressAdventure else { return nil }
        guard playing.persistentModelID != adventure.persistentModelID else { return playing }
        mapModel.select(playing)
        mapModel.isEditingAdventure = false
        var path = sheetPath.wrappedValue
        if !path.isEmpty { path.removeLast() }
        path.append(playing)
        sheetPath.wrappedValue = path
        return playing
    }

    /// Marks the adventure as started and opens its first stop.
    private func startAdventure() {
        guard let target = adventureForPlay(), let waypoint = target.orderedWaypoints.first else { return }
        target.status = .started
        try? target.modelContext?.save()
        collapseFullSheet()
        open(waypoint)
    }

    /// Opens the first stop that has not been checked.
    private func continueAdventure() {
        guard let target = adventureForPlay(), let waypoint = target.nextUncheckedWaypoint else { return }
        collapseFullSheet()
        open(waypoint)
    }

    /// A full-screen sheet drops to the middle so the map is visible while playing.
    private func collapseFullSheet() {
        if mapModel.sheetDetent == .large {
            mapModel.sheetDetent = .medium
        }
    }

    /// Marks the adventure ended. A tap on Restart plays it again from the first stop.
    private func endAdventure() {
        guard let target = progressAdventure, target.isStarted else { return }
        target.status = .ended
        try? target.modelContext?.save()
    }

    /// Marks the adventure completed after every stop has been checked.
    private func completeAdventure() {
        guard let target = progressAdventure, target.isStarted, target.areAllWaypointsChecked else { return }
        target.status = .completed
        try? target.modelContext?.save()
    }

    /// Clears checked progress and opens the first stop.
    private func restartAdventure() {
        guard let target = progressAdventure else { return }
        guard target.status == .ended || target.status == .completed else { return }
        target.resetProgress()
        startAdventure()
    }

    /// Pushes the stop's route, then the stop, so Back returns through both.
    private func open(_ waypoint: Waypoint) {
        let navigation = RouteNavigation(route: waypoint.route)
        navigation.select(waypoint)
        mapModel.isEditingRoute = false
        mapModel.select(waypoint)
        var path = sheetPath.wrappedValue
        path.append(RoutePage.route(navigation))
        path.append(RoutePage.waypoint(navigation))
        sheetPath.wrappedValue = path
    }

    private var kindPicker: some View {
        HStack {
            Text("Type").padding(.trailing, 5)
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
                    sheetPath.wrappedValue.append(RoutePage.route(RouteNavigation(route: route)))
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
                sheetPath.wrappedValue.append(RoutePage.route(RouteNavigation(route: route)))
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
        .accessibilityValue(dayExpansionLabel(isExpanded))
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
                if let day {
                    Text("Day \(day)")
                } else {
                    Text("All Days")
                }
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
                    Text(route.title).font(.headline)
                    Text("(\(route.schedule.display()))").font(.subheadline)
                }
                if let brief = route.subtitle {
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
