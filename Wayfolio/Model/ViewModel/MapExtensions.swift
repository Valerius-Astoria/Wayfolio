//
//  MapExtensions.swift
//  Wayfolio
//
//  Created by ZAKA on 11/27/26.
//

import MapKit

extension MKCoordinateRegion {
    func contains(_ coordinate: CLLocationCoordinate2D) -> Bool {
        guard CLLocationCoordinate2DIsValid(coordinate) else { return false }
        let longitudeDistance = abs(coordinate.longitude - center.longitude)
        // Use the shorter distance around the globe for regions crossing the date line.
        return min(longitudeDistance, 360 - longitudeDistance) <= span.longitudeDelta / 2
            && abs(coordinate.latitude - center.latitude) <= span.latitudeDelta / 2
    }

    static let beijing = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 39.9042, longitude: 116.4074),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )
}
