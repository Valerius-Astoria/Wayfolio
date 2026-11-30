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
    
    @Environment(MapModel.self) var mapModel

    private let locationManager = CLLocationManager()

    var body: some View {
        GeometryReader { proxy in
            @Bindable var mapModel = mapModel
            let maxPadding = proxy.size.height * 0.5
            let sheetPadding = mapModel.sheetHeight > 0 ? mapModel.sheetHeight : maxPadding
            Map(position: $mapModel.cameraPosition, selection: $selection) {
                // Display user location.
                UserAnnotation()
                // Display waypoints on the current routes, numbered by visit order.
                ForEach(mapModel.visibleWaypoints, id: \.persistentModelID) { waypoint in
                    Marker(
                        waypoint.name,
                        monogram: Text("\(waypoint.order + 1)"),
                        coordinate: waypoint.coordinate
                    )
                    .tint(mapModel.color(for: waypoint.route))
                    .tag(MapSelection(MapMarkerID.waypoint(waypoint.persistentModelID)))
                }
                if let place = mapModel.highlightedPlace {
                    Marker(place.name ?? "Place", coordinate: place.location.coordinate)
                        .tag(MapSelection(MapMarkerID.highlightedPlace))
                }
                // Display routes.
                ForEach(mapModel.drawnRoutes) { drawn in
                    ForEach(drawn.paths, id: \.self) { path in
                        MapPolyline(path)
                            .stroke(drawn.color, lineWidth: 5)
                    }
                }
            }
            .task(id: mapModel.directionsFingerprint) {
                await mapModel.loadDirectionsForSelection()
            }
            // Shifts the camera, legal label, and controls into the area not covered by the sheet.
            // Uses the sheet's live height so the map fills in while dragging, not after the detent snaps.
            .safeAreaPadding(.bottom, min(sheetPadding, maxPadding))
            .mapControls {
                MapUserLocationButton()
            }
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
                if case .waypoint(let id) = newSelection?.value,
                   let waypoint = mapModel.visibleWaypoints.first(where: { $0.persistentModelID == id }) {
                    mapModel.focusCamera(on: waypoint)
                    mapModel.revealInSheet(waypoint)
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
}


/// Tags for map markers: a route waypoint, or the place highlighted from search.
private enum MapMarkerID: Hashable {
    case waypoint(PersistentIdentifier)
    case highlightedPlace
}

#Preview {
    MapView()
        .environment(MapModel())
}
