//
//  MapView.swift
//  Wayfolio
//
//  Created by ZAKA on 11/27/26.
//

import SwiftUI
import MapKit
import SwiftData

struct MapView: View {
    @State private var selection: MapSelection<MapMarkerID>?
    @State private var selectedPOICategories: Set<MKPointOfInterestCategory> = []
    @State private var showsPublicAdventures = false
    @Query private var adventures: [Adventure]
    /// Ties the location button to this map when the control sits in an overlay.
    @Namespace private var mapScope

    @Environment(MapModel.self) var mapModel

    private let locationManager = CLLocationManager()

    var body: some View {
        GeometryReader { proxy in
            @Bindable var mapModel = mapModel
            let maxPadding = proxy.size.height * 0.5
            let sheetPadding = mapModel.sheetHeight > 0 ? mapModel.sheetHeight : maxPadding
            Map(position: $mapModel.cameraPosition, selection: $selection, scope: mapScope) {
                UserAnnotation()
                if showsSearchAdventureMarkers {
                    publicAdventureMarkers
                }
                waypointMarkers
                highlightedPlaceMarker
                routeOverlays
            }
            .mapStyle(.standard(pointsOfInterest: selectedPOICategories.isEmpty
                ? .all
                : .including(Array(selectedPOICategories))))
            .task(id: mapModel.directionsFingerprint) {
                await mapModel.loadDirectionsForSelection()
            }
            // Shifts the camera, legal label, and controls into the area not covered by the sheet.
            // Uses the sheet's live height so the map fills in while dragging, not after the detent snaps.
            .safeAreaPadding(.bottom, min(sheetPadding, maxPadding))
            .overlay(alignment: .topTrailing) {
               GlassEffectContainer(spacing: 10) {
                   VStack(spacing: 10) {
                       MapUserLocationButton(scope: mapScope)
                           .buttonStyle(.plain)
                           .buttonBorderShape(.circle)
                           .frame(width: 44, height: 44)
                           .glassEffect(.regular.interactive(), in: .circle)

                       MapPOIFilterMenu(selectedCategories: $selectedPOICategories)

                       Toggle(isOn: $showsPublicAdventures) {
                           Label("Show Public Adventures", systemImage: showsPublicAdventures ? "map.fill" : "map")
                               .labelStyle(.iconOnly)
                               .font(.headline)
                               .foregroundStyle(showsPublicAdventures && isSearchSheet ? Color.accentColor : .primary)
                               .frame(width: 44, height: 44)
                       }
                       .toggleStyle(.button)
                       .buttonStyle(.plain)
                       .glassEffect(.regular.interactive(), in: .circle)
                       .disabled(!isSearchSheet)
                   }
               }
               .padding(.trailing, 12)
               .padding(.top, 8)
           }
            .mapControls {
           }
            .mapScope(mapScope)
            .mapFeatureSelectionDisabled { feature in
                feature.kind != .pointOfInterest   // ignore city labels, terrain, etc.
            }
            .onAppear {
                locationManager.requestWhenInUseAuthorization()
            }
            .onMapCameraChange(frequency: .onEnd) { context in
                mapModel.visibleRegion = context.region
            }
            .onChange(of: selection) { _, newSelection in
                switch newSelection?.value {
                case .waypoint(let id):
                    if let waypoint = mapModel.visibleWaypoints.first(where: { $0.persistentModelID == id }) {
                        mapModel.revealInSheet(waypoint)
                    }
                case .adventure(let id):
                    if let adventure = adventures.first(where: { $0.persistentModelID == id }) {
                        open(adventure)
                    }
                default:
                    break
                }
            }
            .onChange(of: mapModel.highlightedPlace) { _, place in
                selection = place == nil ? nil : MapSelection(.highlightedPlace)
            }
            .task(id: selection?.feature) {
                guard let feature = selection?.feature else { return }
                let item = try? await MKMapItemRequest(feature: feature).mapItem
                guard let item else { return }
                mapModel.revealInSheet(item)
            }
            .onChange(of: mapModel.navigationPath.count) { oldCount, newCount in
                mapModel.handleNavigationPop(from: oldCount, to: newCount)
            }
        }
//        .ignoresSafeArea()
    }

    /// The Map tab's sheet is on the Search page, not a page pushed from it or the User tab.
    private var isSearchSheet: Bool {
        mapModel.selectedSheetTab == .map && mapModel.navigationPath.isEmpty
    }

    /// Covers follow the Map button, and only while Search is the sheet page.
    private var showsSearchAdventureMarkers: Bool {
        showsPublicAdventures && isSearchSheet
    }

    /// Opens the adventure the way a row in Search does.
    private func open(_ adventure: Adventure) {
        mapModel.isEditingAdventure = false
        mapModel.select(adventure)
        if mapModel.sheetDetent == .fraction(0.15) {
            mapModel.sheetDetent = .medium
        }
        mapModel.navigationPath.append(adventure)
        selection = nil
    }

    @MapContentBuilder
    private var publicAdventureMarkers: some MapContent {
        ForEach(adventures.filter(\.isPublished), id: \.persistentModelID) { adventure in
            if let firstStop = adventure.orderedWaypoints.first,
               mapModel.visibleRegion.contains(firstStop.coordinate) {
                AdventureMarker(adventure: adventure, coordinate: firstStop.coordinate)
                    .tag(MapSelection(MapMarkerID.adventure(adventure.persistentModelID)))
            }
        }
    }

    /// Waypoints on the current routes, numbered by visit order.
    @MapContentBuilder
    private var waypointMarkers: some MapContent {
        ForEach(mapModel.visibleWaypoints, id: \.persistentModelID) { waypoint in
            waypointMarker(waypoint)
        }
    }

    private func waypointMarker(_ waypoint: Waypoint) -> some MapContent {
        let number = Text(verbatim: String(waypoint.order + 1))
        return Marker(waypoint.name, monogram: number, coordinate: waypoint.coordinate)
            .tint(mapModel.color(for: waypoint.route))
            .tag(MapSelection(MapMarkerID.waypoint(waypoint.persistentModelID)))
    }

    @MapContentBuilder
    private var highlightedPlaceMarker: some MapContent {
        if let place = mapModel.highlightedPlace {
            Marker(place.name ?? "Place", coordinate: place.location.coordinate)
                .tag(MapSelection(MapMarkerID.highlightedPlace))
        }
    }

    @MapContentBuilder
    private var routeOverlays: some MapContent {
        ForEach(mapModel.drawnRoutes) { drawn in
            ForEach(drawn.paths, id: \.self) { path in
                MapPolyline(path)
                    .stroke(drawn.color, lineWidth: 5)
            }
        }
    }
}


/// Identifies selectable markers independently of Apple Maps features.
private enum MapMarkerID: Hashable {
    case adventure(PersistentIdentifier)
    case waypoint(PersistentIdentifier)
    case highlightedPlace
}

#Preview {
    MapView()
        .modelContainer(SampleData.shared.modelContainer)
        .environment(MapModel())
}
