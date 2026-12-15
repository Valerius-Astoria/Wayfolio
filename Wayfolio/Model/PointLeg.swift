//
//  PointLeg.swift
//  Wayfolio
//
//  Created by ZAKA on 11/20/26.
//

import MapKit
import SwiftData

/// The journey between two consecutive waypoints.
///
/// The path comes from Apple Maps directions.
@Model nonisolated class PointLeg: SyncModel {
    var syncState: SyncState = SyncState.dirty
    var remoteVersion: Int64?
    var deletedAt: Date?
    var mutationID = UUID()
    var fingerprint: String?
    /// The payload last confirmed by the server, the base for merging concurrent edits.
    var syncBase: Data?
    var id = UUID()
    var updatedAt = Date.now

    var startingPoint: Waypoint
    var endPoint: Waypoint
    var transportType: TransportType

    var expectedTravelTime: Double?
    var distance: Double?
    var order: Int

    var route: Route

    init(startingPoint: Waypoint,
         endPoint: Waypoint,
         transportType: TransportType,
         order: Int,
         route: Route) {
        self.startingPoint = startingPoint
        self.endPoint = endPoint
        self.transportType = transportType
        self.order = order
        self.route = route
    }

    /// Requests directions from Apple Maps and saves the travel time and distance.
    ///
    /// - Returns: The first route found, or `nil` if there is none.
    /// - Throws: An `MKError` if the directions request fails.
    func getOfficialDirections() async throws -> MKRoute? {
        let request = MKDirections.Request()
        await request.source = startingPoint.getMKMapItem()
        await request.destination = endPoint.getMKMapItem()
        request.transportType = transportType.directionsTransportType
        let route = try await MKDirections(request: request).calculate().routes.first
        guard self.route.adventure.canEdit else { return route }
        self.expectedTravelTime = route?.expectedTravelTime
        self.distance = route?.distance
        return route
    }
}

/// How the user travels along a leg.
nonisolated enum TransportType: CaseIterable, Codable {
    case walking, cycling, automobile, transit

    /// An SF Symbol name for the transport type.
    var systemImage: String {
        switch self {
        case .walking:
            "figure.walk"
        case .cycling:
            "figure.bicycle"
        case .automobile:
            "figure.car"
        case .transit:
            "bus"
        }
    }

    /// The matching transport type for an Apple Maps directions request.
    var directionsTransportType: MKDirectionsTransportType {
        switch self {
        case .walking:
            .walking
        case .cycling:
            .cycling
        case .automobile:
            .automobile
        case .transit:
            .transit
        }
    }

    /// A short display name, such as "walk".
    var label: IconLabel {
        switch self {
        case .walking:
            IconLabel(name: String(appLocalized: "walking"), icon: "figure.walk")
        case .cycling:
            IconLabel(name: String(appLocalized: "ride"), icon: "bicycle")
        case .automobile:
            IconLabel(name: String(appLocalized: "drive"), icon: "car.fill")
        case .transit:
            IconLabel(name: String(appLocalized: "public"), icon: "bus.fill")
        }
    }
}
