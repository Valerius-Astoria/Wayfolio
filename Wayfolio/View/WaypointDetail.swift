//
//  WaypointDetail.swift
//  Wayfolio
//
//  Created by ZAKA on 11/23/26.
//

import SwiftUI
import SwiftData

struct WaypointDetail: View {
    @State private var editMode: EditMode = .inactive
    @State private var isEditingHours = false
    @State private var draftHours = Hours()
    @State private var isCheckingWaypoint = false
    @State private var checkPressCount = 0
    @State private var checkFailureMessage = ""
    @State private var isShowingCheckFailure = false
    @FocusState private var isTextFieldFocused: Bool
    
    @Bindable var waypoint: Waypoint
    let navigation: RouteNavigation
    @Environment(MapModel.self) var mapModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sheetPath) private var sheetPath
    private var isEditing: Bool { waypoint.route.adventure.canEdit && editMode.isEditing }
    private var isOwnedByCurrentUser: Bool {
        waypoint.route.adventure.owner.isSignedInUser
    }
    /// Hidden while editing, and while the sheet rests at the bottom of the screen.
    private var showsWaypointControls: Bool {
        !isEditing && mapModel.sheetDetent != .fraction(0.15)
    }

    var body: some View {
        if !isEditing {
            HStack {
                VStack {
                    Text("Schedule").font(.title3)
                    Text(waypoint.schedule.display()).font(.subheadline)
                }
                .padding(.horizontal)
                
                Divider().frame(height: 36)
                
                VStack {
                    Text("Open Now").font(.title3)
                    if let isOpening = waypoint.isOpening {
                        Text(openStateLabel(isOpening))
                            .foregroundStyle(isOpening ? Color.green : .red)
                            .font(.subheadline)
                    } else {
                        Text("Unknown")
                            .foregroundStyle(Color.gray)
                            .font(.subheadline)
                    }
                }
                .padding(.horizontal)
                
                Divider().frame(height: 36)
                
                VStack {
                    Text("Status").font(.title3)
                    Text(checkStateLabel)
                        .foregroundStyle(waypoint.isChecked ? Color.green : .gray)
                        .font(.subheadline)
                }
                .padding(.horizontal)
            }
            .padding(.top, 8)
        }
        
        List {
            if isEditing {
                HStack {
                    Text("Title").padding(.trailing, 5)
                    TextField(waypoint.name, text: $waypoint.name)
                        .foregroundStyle(.secondary)
                        .focused($isTextFieldFocused)
                }
            }
            
            if isEditing {
                Section("Schedule") {
                    ScheduleEditor(schedule: $waypoint.schedule)
                }
            }
            if isEditing || waypoint.intro?.isEmpty == false {
                Section("Introduction") {
                    if isEditing {
                        TextField("Introduction", text: $waypoint.intro.orEmpty, axis: .vertical)
                            .lineLimit(1...)
                            .focused($isTextFieldFocused)
                    } else if let intro = waypoint.intro {
                        Text(intro)
                    }
                }
            }
            if isEditing || !waypoint.clues.isEmpty {
                Section("Clues") {
                    ForEach(waypoint.orderedClues, id: \.persistentModelID) { clue in
                        if isEditing {
                            clueEditor(clue)
                        } else {
                            Button {
                                mapModel.isEditingClue = false
                                sheetPath.wrappedValue.append(clue)
                            } label: {
                                HStack {
                                    clueRow(clue)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .onDelete(perform: waypoint.deleteClues(at:))
                    .onMove { source, destination in
                        guard isEditing else { return }
                        waypoint.moveClues(from: source, to: destination)
                    }
                    if isEditing {
                        Button {
                            let clue = waypoint.addClue()
                            mapModel.isEditingClue = true
                            mapModel.sheetDetent = .large
                            sheetPath.wrappedValue.append(clue)
                        } label: {
                            AddRow("Add a clue")
                        }
                        .deleteDisabled(true)
                        .moveDisabled(true)
                    }
                }
            }
            if isEditing || waypoint.hours != nil {
                Section("Hours") {
                    if isEditing, waypoint.hours != nil {
                        // A button, not a `NavigationLink`: a list in edit mode ignores taps on links.
                        Button("Edit Hours", action: openHoursEditor)
                        Button("Remove Hours", role: .destructive) {
                            waypoint.hours = nil
                        }
                    } else if let hours = waypoint.hours {
                        VStack {
                            ForEach(hours.grouped()) { group in
                                HStack(alignment: .firstTextBaseline) {
                                    Text("\(group.daysDisplay()): ")
                                    Text(group.hoursDisplay())
                                        .multilineTextAlignment(.trailing)
                                        .foregroundStyle(group.isClosed ? .red : .secondary)
                                }
                            }
                        }
                    } else if isEditing {
                        Button("Add Hours", action: openHoursEditor)
                    }
                }
            }
            Section("Details") {
                HStack {
                    Text("Check-in").padding(.trailing)
                    if isEditing, !waypoint.isChecked {
                        Stepper(
                            "\(Int(waypoint.checkRadius.rounded())) m",
                            value: $waypoint.checkRadius,
                            in: 10...2000,
                            step: 10
                        )
                        .foregroundStyle(.secondary)
                    } else {
                        Text("\(Int(waypoint.checkRadius.rounded())) m")
                            .foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Text("Phone").padding(.trailing)
                    if isEditing {
                        TextField("Phone", text: $waypoint.phoneNumber.orEmpty, axis: .vertical)
                    } else {
                        Group {
                            if let phone = waypoint.phoneNumber {
                                Text(phone)
                            } else {
                                Text("Unknown")
                            }
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Text("Website").padding(.trailing)
                    if isEditing {
                        TextField("Website", text: Binding(
                            get: { waypoint.url?.absoluteString ?? "" },
                            set: { waypoint.url = $0.isEmpty ? nil : URL(string: $0) }
                        ))
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    } else {
                        Group {
                            if let website = waypoint.url?.absoluteString {
                                Text(website)
                            } else {
                                Text("Unknown")
                            }
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Text("Address").padding(.trailing)
                    if isEditing {
                        TextField("Address", text: $waypoint.fullAddress.orEmpty, axis: .vertical)
                    } else {
                        if waypoint.fullAddress != nil {
                            Text(waypoint.fullAddress ?? "")
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Unknown")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .safeAreaInset(edge: .bottom) {
            if showsWaypointControls {
                let neighbors = navigation.neighbors
                GlassEffectContainer(spacing: 12) {
                    HStack {
                        Button {
                            navigate(to: neighbors.previous)
                        } label: {
                            Label("Prev", systemImage: "chevron.left")
                                .font(.headline)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                        .disabled(neighbors.previous == nil)

                        Spacer(minLength: 0)

                        if waypoint.route.adventure.isStarted && isOwnedByCurrentUser {
                            Button(action: toggleWaypointCheck) {
                                let checkmark = Image(systemName: "checkmark")
                                    .font(.headline.weight(.bold))
                                checkmark
                                    .foregroundStyle(.primary)
                                    .overlay {
                                        Color.green
                                            .scaleEffect(y: waypoint.isChecked ? 1 : 0, anchor: .bottom)
                                            .mask(checkmark)
                                    }
                                    .animation(.easeInOut(duration: 0.25), value: waypoint.isChecked)
                                    .symbolEffect(.wiggle, value: !reduceMotion && waypoint.isChecked)
                                    .opacity(isCheckingWaypoint ? 0 : 1)
                                    .overlay {
                                        if isCheckingWaypoint { ProgressView() }
                                    }
                                    .frame(width: 50, height: 50)
                                    .contentShape(.circle)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(.regular.interactive(), in: .circle)
                            .sensoryFeedback(.impact(weight: .light), trigger: checkPressCount)
                            .accessibilityLabel(checkButtonLabel)
                            .disabled(isCheckingWaypoint || !isOwnedByCurrentUser || waypoint.isChecked)

                            Spacer(minLength: 0)
                        }

                        Button {
                            navigate(to: neighbors.next)
                        } label: {
                            Label("Next", systemImage: "chevron.right")
                                .labelStyle(.trailingIcon)
                                .font(.headline)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                        .disabled(neighbors.next == nil)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)

            }
        }
        // Outside the list, because SwiftUI ignores a destination placed in a lazy container's row.
        .navigationDestination(isPresented: $isEditingHours) {
            HoursEditor(hours: $draftHours)
                .environment(\.editMode, .constant(.inactive))
        }
        .onChange(of: isEditingHours) { wasEditing, isEditingNow in
            if wasEditing, !isEditingNow {
                commitHoursEditor()
            }
        }
        .alert("Couldn’t Check In", isPresented: $isShowingCheckFailure) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(checkFailureMessage)
        }
        .navigationTitle(waypoint.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if waypoint.route.adventure.canEdit {
                EditButton()
            }
        }
        .environment(\.editMode, $editMode)
    }

    /// Opens the hours editor on a copy so nothing is saved until the user leaves the page.
    private func openHoursEditor() {
        draftHours = waypoint.hours ?? Hours()
        isEditingHours = true
    }

    /// Writes the draft if the user picked any days; otherwise leaves hours unset.
    private func commitHoursEditor() {
        waypoint.hours = draftHours.periods.isEmpty ? nil : draftHours
    }

    private func navigate(to destination: Waypoint?) {
        guard let destination, navigation.waypoint == waypoint else { return }
        navigation.select(destination)
        mapModel.select(destination)
    }

    private func openStateLabel(_ isOpening: Bool) -> LocalizedStringKey {
        isOpening ? "Open" : "Closed"
    }

    private var checkStateLabel: LocalizedStringKey {
        waypoint.isChecked ? "Checked" : "Unchecked"
    }

    private var checkButtonLabel: LocalizedStringKey {
        if isCheckingWaypoint { return "Checking Waypoint" }
        return "Check Waypoint"
    }

    private func toggleWaypointCheck() {
        guard !isCheckingWaypoint, isOwnedByCurrentUser, waypoint.route.adventure.isStarted, !waypoint.isChecked else { return }
        checkPressCount += 1

        isCheckingWaypoint = true
        Task { @MainActor in
            defer { isCheckingWaypoint = false }

            do {
                try await waypoint.check()
            } catch {
                showCheckFailure(error)
            }
        }
    }

    private func showCheckFailure(_ error: Error) {
        checkFailureMessage = error.userMessage
        isShowingCheckFailure = true
    }

    private func clueEditor(_ clue: Clue) -> some View {
        @Bindable var clue = clue
        return HStack {
            IconMenu(selection: $clue.icon, choices: Clue.Symbol.allCases)
                .padding(.trailing, 5)
                .foregroundStyle(.blue)
            TextField("Name", text: $clue.name)
                .focused($isTextFieldFocused)
        }
        .listRowBackground(Color.clear)
    }

    private func clueRow(_ clue: Clue) -> some View {
        Label {
            VStack(alignment: .leading) {
                HStack {
                    if clue.isChecked {
                        Circle()
                            .fill(.green)
                            .frame(width: 9, height: 9)
                    }
                    Text(clue.name)
                    ForEach(clue.icons, id: \.self) { label in
                        Image(systemName: label.icon)
                            .foregroundStyle(label.color)
                            .font(.footnote)
                    }
                }

                if let brief = clue.brief {
                    Text(brief)
                        .font(.footnote)
                        .foregroundStyle(.gray)
                }
            }
        } icon: {
            Image(systemName: clue.icon)
        }
    }
}

#Preview {
    let waypoint = Adventure.sampleData.first!.routes.first!.waypoints.first!
    let navigation = RouteNavigation(route: waypoint.route)
    NavigationStack {
        WaypointDetail(waypoint: waypoint, navigation: navigation)
    }
    .environment(MapModel())
}
