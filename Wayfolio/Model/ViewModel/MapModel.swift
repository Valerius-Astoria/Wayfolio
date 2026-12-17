//
//  MapModel.swift
//  Wayfolio
//
//  Created by ZAKA on 11/27/26.
//

import Foundation
import MapKit
import SwiftUI
import SwiftData

@Observable
class MapModel: NSObject, MKLocalSearchCompleterDelegate {
    // MARK: - Map state
    /// Follows the user; falls back to Beijing if location is unavailable.
    var cameraPosition: MapCameraPosition = .userLocation(fallback: .region(.beijing))
    var selectedAdventure: Adventure?
    var selectedRoute: Route?
    var selectedWaypoint: Waypoint?
    /// The Apple Maps place currently shown in the sheet, if any.
    var selectedPOI: MKMapItem?
    /// Paths to draw for the current selection, grouped by route so each can use its own color.
    var drawnRoutes: [DrawnRoute] = []
    var navigationPath = NavigationPath() // Map tab sheet stack
    /// User tab sheet stack, so a place picked on the map can open `POIDetailView` there too.
    var userNavigationPath = NavigationPath()
    /// Which sheet tab is showing. Place pages are pushed onto that tab's stack.
    var selectedSheetTab: SheetStack = .map
    /// Height of the search sheet over the map.
    var sheetDetent: PresentationDetent = .medium
    /// Live height of the presented sheet, updated while the user drags.
    var sheetHeight: CGFloat = 0
    /// `AdventureDetail`'s edit mode. Stays on while a route is pushed from the editor.
    var adventureEditMode: EditMode = .inactive
    var isEditingAdventure: Bool {
        get { adventureEditMode.isEditing }
        set { adventureEditMode = newValue ? .active : .inactive }
    }
    /// `RouteDetail`'s edit mode. Stays on while a POI is pushed so that page can add a waypoint.
    var routeEditMode: EditMode = .inactive
    var isEditingRoute: Bool {
        get { routeEditMode.isEditing }
        set { routeEditMode = newValue ? .active : .inactive }
    }
    /// `ClueDetail`'s edit mode. Turned on when a new clue is added.
    var clueEditMode: EditMode = .inactive
    var isEditingClue: Bool {
        get { clueEditMode.isEditing }
        set { clueEditMode = newValue ? .active : .inactive }
    }
    /// Skips camera updates when the path is rewritten while a POI page is on screen.
    private var ignoreNextPop = false
    /// New adventures and routes that have not been submitted with Done.
    private var drafts: [NavigationDraft] = []

    /// The map area currently on screen, used to rank place-search results.
    var visibleRegion: MKCoordinateRegion = .beijing
    /// Autocomplete suggestions for the route editor's place search.
    var placeCompletions: [MKLocalSearchCompletion] = []
    /// The place picked from search, shown as a highlighted marker on the map.
    var highlightedPlace: MKMapItem?
    @ObservationIgnored
    private let searchCompleter = MKLocalSearchCompleter()

    override init() {
        super.init()
        searchCompleter.delegate = self
        searchCompleter.resultTypes = [.pointOfInterest, .address]
    }

    /// Distinct colors for routes in an adventure. At most 10 routes are shown.
    static let routeColors: [Color] = [
        .blue, .orange, .green, .purple, .pink,
        .mint, .indigo, .teal, .brown, .cyan
    ]

    /// Changes when the map should reload polylines: a selected route, otherwise the selected adventure.
    var directionsSelectionID: PersistentIdentifier? {
        selectedRoute?.persistentModelID ?? selectedAdventure?.persistentModelID
    }

    /// Reloads directions when the selected adventure/route changes, or when its waypoints are edited.
    var directionsFingerprint: String {
        let parent = directionsSelectionID.map { String(describing: $0) } ?? ""
        let waypoints = visibleWaypoints
            .map { "\($0.persistentModelID):\($0.order):\($0.latitude):\($0.longitude)" }
            .joined(separator: ",")
        return "\(parent)|\(waypoints)"
    }

    /// Waypoints to pin on the map: the selected route's stops, or every stop in the selected adventure.
    var visibleWaypoints: [Waypoint] {
        if let selectedRoute {
            selectedRoute.orderedWaypoints
        } else if let selectedAdventure {
            selectedAdventure.orderedWaypoints
        } else {
            []
        }
    }
    
    /// Clears selections and navigation before the sign-out wipe deletes the account's records.
    func resetForSignOut() {
        selectedAdventure = nil
        selectedRoute = nil
        selectedWaypoint = nil
        selectedPOI = nil
        highlightedPlace = nil
        drawnRoutes = []
        drafts.removeAll()
        ignoreNextPop = false
        navigationPath = NavigationPath()
        userNavigationPath = NavigationPath()
        adventureEditMode = .inactive
        routeEditMode = .inactive
        clueEditMode = .inactive
    }

    func select(_ adventure: Adventure, preservesRouteEditing: Bool = false) {
        selectedAdventure = adventure
        selectedRoute = nil
        selectedWaypoint = nil
        if !preservesRouteEditing {
            isEditingRoute = false
        }
        
        guard let rect = Self.fittingRect(for: adventure.coordinates) else { return }
        withAnimation(.easeInOut(duration: 1.5)) {
            cameraPosition = .rect(rect)
        }
    }
    
    func select(_ route: Route) {
        selectedAdventure = route.adventure
        selectedRoute = route
        selectedWaypoint = nil
        
        guard let rect = Self.fittingRect(for: route.coordinates, minSideLength: 300) else { return }
        withAnimation(.easeInOut(duration: 1.5)) {
            cameraPosition = .rect(rect)
        }
    }
    
    func select(_ waypoint: Waypoint) {
        selectedAdventure = waypoint.route.adventure
        selectedRoute = waypoint.route
        selectedWaypoint = waypoint
        focusCamera(on: waypoint)
    }

    /// Frames the map on `waypoint`.
    func focusCamera(on waypoint: Waypoint) {
        focusCamera(on: waypoint.coordinate)
    }

    /// Frames the map on an Apple Maps place.
    func focusCamera(on item: MKMapItem) {
        focusCamera(on: item.location.coordinate)
    }

    /// Frames the map on `coordinate`.
    func focusCamera(on coordinate: CLLocationCoordinate2D) {
        guard let rect = Self.fittingRect(for: [coordinate], minSideLength: 150) else { return }
        withAnimation(.easeInOut(duration: 1.5)) {
            cameraPosition = .rect(rect)
        }
    }

    /// Updates place autocomplete, preferring results near the current camera.
    func searchPlaces(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            placeCompletions = []
            searchCompleter.queryFragment = ""
            return
        }
        searchCompleter.region = visibleRegion
        searchCompleter.queryFragment = trimmed
    }

    /// Resolves a completion, highlights it, moves the camera, collapses the sheet, and opens `POIDetailView`.
    func selectPlace(_ completion: MKLocalSearchCompletion) async {
        let request = MKLocalSearch.Request(completion: completion)
        request.region = visibleRegion
        guard let item = try? await MKLocalSearch(request: request).start().mapItems.first else { return }
        highlightedPlace = item
        focusCamera(on: item)
        sheetDetent = .medium
        revealInSheet(item)
    }

    /// Replaces the sheet stack with adventure → route → waypoint so a map pin can open the matching pages.
    func revealInSheet(_ waypoint: Waypoint) {
        if selectedPOI != nil {
            ignoreNextPop = true
            selectedPOI = nil
        }
        select(waypoint)
        let navigation = RouteNavigation(route: waypoint.route)
        navigation.select(waypoint)
        var path = NavigationPath()
        path.append(waypoint.route.adventure)
        path.append(RoutePage.route(navigation))
        path.append(RoutePage.waypoint(navigation))
        navigationPath = path
    }

    /// Pushes the place onto the visible sheet stack so Back returns to the page underneath.
    func revealInSheet(_ item: MKMapItem) {
        if let currentID = selectedPOI?.identifier?.rawValue,
           currentID == item.identifier?.rawValue {
            return
        }
        mutateActivePath { path in
            if selectedPOI != nil {
                ignoreNextPop = true
                if !path.isEmpty { path.removeLast() }
            }
            path.append(item)
        }
        selectedPOI = item
    }

    /// Writes `body` into the navigation stack of the sheet tab that is on screen.
    private func mutateActivePath(_ body: (inout NavigationPath) -> Void) {
        switch selectedSheetTab {
        case .map: body(&navigationPath)
        case .user: body(&userNavigationPath)
        }
    }

    /// After a back navigation, frames the map on the page that's now on top.
    ///
    /// `listDepth` is the stack index of the adventure list: `0` for Search, `1` for My Adventures
    /// (under the profile). Counts are mapped to that list so both tabs share the same camera rules.
    func handleNavigationPop(from oldCount: Int, to newCount: Int, listDepth: Int = 0) {
        let oldDepth = oldCount - listDepth
        let newDepth = newCount - listDepth
        guard newDepth < oldDepth else { return }
        if ignoreNextPop {
            ignoreNextPop = false
            return
        }
        if selectedPOI != nil {
            selectedPOI = nil
            return
        }
        switch newDepth {
        case 3:
            isEditingClue = false
        case 2:
            isEditingClue = false
            if let selectedRoute { select(selectedRoute) }
        case 1:
            isEditingClue = false
            // Keep route edit mode until RouteDetail has left, so its toolbar doesn't change mid-pop.
            if let selectedAdventure { select(selectedAdventure, preservesRouteEditing: true) }
        default:
            selectedAdventure = nil
            selectedRoute = nil
            selectedWaypoint = nil
            isEditingClue = false
        }
    }

    /// The map color for `route`, based on its position among the adventure's routes.
    func color(for route: Route) -> Color {
        let index = route.adventure.orderedRoutes.firstIndex {
            $0.persistentModelID == route.persistentModelID
        } ?? 0
        return Self.routeColors[index % Self.routeColors.count]
    }

    // MARK: - Drafts

    /// Remembers a newly created adventure or route until Done, or until the user pops it.
    func beginDraft(_ model: some PersistentModel, depth: Int, stack: SheetStack) {
        drafts.removeAll { $0.id == model.persistentModelID }
        drafts.append(NavigationDraft(id: model.persistentModelID, isAdventure: model is Adventure, depth: depth, stack: stack))
    }

    /// Keeps a new adventure or route after the user submits with Done.
    func commitDraft(_ model: some PersistentModel) {
        drafts.removeAll { $0.id == model.persistentModelID }
    }

    func isDraft(_ model: some PersistentModel) -> Bool {
        drafts.contains { $0.id == model.persistentModelID }
    }

    /// Deletes one unsubmitted draft after its page has left the stack.
    func discardDraft(id: PersistentIdentifier, in context: ModelContext) {
        guard let draft = drafts.first(where: { $0.id == id }) else { return }
        discard(draft, in: context)
        drafts.removeAll { $0.id == id }
        try? context.save()
    }

    /// `registeredModel(for:)` force-casts to the requested type, so check the draft's type before fetching.
    private func discard(_ draft: NavigationDraft, in context: ModelContext) {
        if draft.isAdventure, let adventure: Adventure = context.registeredModel(for: draft.id) {
            if selectedAdventure?.persistentModelID == adventure.persistentModelID {
                selectedAdventure = nil
                selectedRoute = nil
                selectedWaypoint = nil
                isEditingAdventure = false
            }
            adventure.tombstone()
        } else if !draft.isAdventure, let route: Route = context.registeredModel(for: draft.id) {
            if selectedRoute?.persistentModelID == route.persistentModelID {
                selectedRoute = nil
                selectedWaypoint = nil
                isEditingRoute = false
            }
            route.adventure.delete([route])
        }
    }

    /// Fills `drawnRoutes` from the current selection's point legs.
    ///
    /// A selected route uses only that route's legs; otherwise every leg of the selected adventure is used.
    /// Each leg requests Apple Maps directions.
    func loadDirectionsForSelection() async {
        let routes: [Route] = if let selectedRoute {
            [selectedRoute]
        } else if let selectedAdventure {
            selectedAdventure.orderedRoutes
        } else {
            []
        }

        drawnRoutes = routes.map { route in
            route.rebuildLegs()
            return DrawnRoute(id: route.persistentModelID, color: color(for: route))
        }

        for (index, route) in routes.enumerated() {
            guard !Task.isCancelled, drawnRoutes.indices.contains(index),
                  drawnRoutes[index].id == route.persistentModelID else { return }
            for leg in route.orderedPointlegs {
                let directions = try? await leg.getOfficialDirections()
                // Navigation can clear the overlays while MapKit is still answering.
                guard !Task.isCancelled, drawnRoutes.indices.contains(index),
                      drawnRoutes[index].id == route.persistentModelID else { return }
                if let directions { drawnRoutes[index].paths.append(directions) }
            }
        }
    }
    
    // MARK: - Camera helper

    /// A map rectangle that contains every coordinate, padded so a single point isn't zoomed in too tightly.
    private static func fittingRect(for coordinates: [CLLocationCoordinate2D], minSideLength: Double = 1000) -> MKMapRect? {
        guard !coordinates.isEmpty else { return nil }

        let rect = coordinates.reduce(MKMapRect.null) { partial, coordinate in
            let point = MKMapPoint(coordinate)
            return partial.union(MKMapRect(origin: point, size: MKMapSize(width: 0, height: 0)))
        }

        let centerLatitude = MKMapPoint(x: rect.midX, y: rect.midY).coordinate.latitude
        let minSide = MKMapPointsPerMeterAtLatitude(centerLatitude) * minSideLength

        let width = max(rect.width * 1.4, minSide)
        let height = max(rect.height * 1.4, minSide)

        return MKMapRect(x: rect.midX - width / 2,
                         y: rect.midY - height / 2,
                         width: width,
                         height: height)
    }
}

// MARK: - MKLocalSearchCompleterDelegate

extension MapModel {
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        placeCompletions = completer.results
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        placeCompletions = []
    }
}

/// Which tab's `NavigationStack` a draft was created on.
enum SheetStack: Hashable {
    case map
    case user
}

/// A newly created adventure or route that still needs Done to be kept.
private struct NavigationDraft: Equatable {
    var id: PersistentIdentifier
    /// An `Adventure` draft; otherwise a `Route`.
    var isAdventure: Bool
    var depth: Int
    var stack: SheetStack
}

/// Drawable geometry for one `Route`, including the color used for its path and pins.
struct DrawnRoute: Identifiable {
    let id: PersistentIdentifier
    let color: Color
    var paths: [MKRoute] = []
}
