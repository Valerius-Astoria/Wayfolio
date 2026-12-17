//
//  Waypoint.swift
//  Wayfolio
//
//  Created by ZAKA on 11/19/26.
//

import MapKit
import SwiftData

/// A place to visit during an adventure.
///
/// A waypoint is either a point of interest from Apple Maps (`isPOI`) or a custom place
/// created from raw coordinates.
@Model nonisolated class Waypoint: SyncModel {
    var syncState: SyncState = SyncState.dirty
    var remoteVersion: Int64?
    var deletedAt: Date?
    var mutationID = UUID()
    var fingerprint: String?
    /// The payload last confirmed by the server, the base for merging concurrent edits.
    var syncBase: Data?
    var id = UUID()
    var updatedAt = Date.now
    var sourceID: UUID?

    var name: String
    var icon: String
    var intro: String?
    var schedule: Schedule
    var isChecked: Bool
    /// How close, in meters, the user must be to check in. Each stop can use its own distance.
    var checkRadius: Double = 100
    /// Must be within `checkRadius` of this stop. The recorded arrival is stored after a successful check-in.
    var location: LocationCondition?
    
    var latitude: Double
    var longitude: Double
    var poiIdentifier: String?
    var phoneNumber: String?
    var fullAddress: String?
    var shortAddress: String?
    var url: URL?
    var hours: Hours?
    var order: Int

    @Relationship(deleteRule: .cascade, inverse: \Clue.waypoint)
    var allClues: [Clue] = []
    var clues: [Clue] {
        get { allClues.filter { $0.deletedAt == nil } }
        set { allClues = newValue + allClues.filter { $0.deletedAt != nil } }
    }
    var route: Route

    /// Initializer for a POI Item.
    ///
    /// Display the custom name and icon it they are set by the user.
    init(item: MKMapItem,
         name: String?,
         icon: String = "mappin",
         intro: String?,
         schedule: Schedule,
         isChecked: Bool = false,
         order: Int,
         route: Route) {
        self.name = name ?? item.name ?? String(appLocalized: "Unnamed")
        self.icon = icon
        self.intro = intro
        self.schedule = schedule
        self.isChecked = isChecked
        self.latitude = item.location.coordinate.latitude
        self.longitude = item.location.coordinate.longitude
        self.poiIdentifier = item.identifier?.rawValue
        self.phoneNumber = item.phoneNumber
        self.fullAddress = item.address?.fullAddress
        self.shortAddress = item.address?.shortAddress
        self.url = item.url
        self.order = order
        self.route = route
    }

    // MARK: Custom map items
    // Drop-a-pin UI is forthcoming. Sample data and directions already use this initializer.

    /// Initializer for a custom waypoint.
    init(name: String,
         icon: String = "mappin",
         intro: String = "",
         schedule: Schedule,
         isChecked: Bool = false,
         latitude: Double,
         longitude: Double,
         phoneNumber: String? = nil,
         fullAddress: String? = nil,
         shortAddress: String? = nil,
         url: URL? = nil,
         order: Int,
         route: Route) {
        self.name = name
        self.icon = icon
        self.intro = intro
        self.schedule = schedule
        self.isChecked = isChecked
        self.latitude = latitude
        self.longitude = longitude
        self.phoneNumber = phoneNumber
        self.fullAddress = fullAddress
        self.shortAddress = shortAddress
        self.url = url
        self.order = order
        self.route = route
    }

    var isPOI: Bool { return poiIdentifier != nil }

    /// The stored latitude and longitude as a map coordinate.
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    /// Whether the place is open right now.
    ///
    /// - Returns: `nil` if the opening hours are unknown. See `Hours.isOpen(at:)`.
    var isOpening: Bool? { hours?.isOpen() }
    
    /// The clues, sorted by `order`.
    var orderedClues: [Clue] {
        clues.sorted { $0.order < $1.order }
    }

    /// Adds an empty clue at the end of the list.
    @discardableResult
    func addClue() -> Clue {
        let clue = Clue(
            clueName: String(appLocalized: "New Clue"),
            detail: "",
            waypoint: self,
            order: (clues.map(\.order).max() ?? -1) + 1
        )
        if clues.contains(where: { $0 === clue }) {
            clues = Array(clues)
        } else {
            clues.append(clue)
        }
        try? modelContext?.save()
        return clue
    }

    func deleteClues(at offsets: IndexSet) {
        guard route.adventure.canEdit else { return }
        let doomed = offsets.map { orderedClues[$0] }
        for clue in doomed {
            clue.tombstone()
        }
        renumberClues()
        try? modelContext?.save()
    }

    /// Reorders clues in `orderedClues` and rewrites each clue's `order` (0-based).
    func moveClues(from source: IndexSet, to destination: Int) {
        guard route.adventure.canEdit else { return }
        var ordered = orderedClues
        let moved = source.sorted().map { ordered[$0] }
        for index in source.sorted(by: >) {
            ordered.remove(at: index)
        }
        let insertion = min(destination - source.count(where: { $0 < destination }), ordered.count)
        ordered.insert(contentsOf: moved, at: insertion)
        for (index, clue) in ordered.enumerated() {
            clue.order = index
        }
        clues = ordered
        try? modelContext?.save()
    }

    /// Sets each remaining clue's `order` to its index in `orderedClues`.
    private func renumberClues() {
        for (index, clue) in orderedClues.enumerated() {
            clue.order = index
        }
    }

    // MARK: - GET MKMapItem
    
    /// The MKMapItem corresponds to the current waypoint.
    ///
    /// - Returns: A map item for the place, used for directions. `nil` if a POI can't be fetched.
    @MainActor
    func getMKMapItem() async -> MKMapItem? {
        guard modelContext != nil, !isDeleted, deletedAt == nil else { return nil }
        return isPOI ? await getPOIMKMapItem() : getCustomMKMapItem()
    }

    /// Fetches the up-to-date map item from Apple Maps using `poiIdentifier`.
    ///
    /// - Returns: The map item, or `nil` if the identifier is missing or the request fails.
    @MainActor
    private func getPOIMKMapItem() async -> MKMapItem? {
        guard let raw = poiIdentifier, let identifier = MKMapItem.Identifier(rawValue: raw) else { return nil }
        let request = MKMapItemRequest(mapItemIdentifier: identifier)
        return try? await request.mapItem
    }

    /// A map item built from the stored coordinates and details.
    ///
    /// Used for directions when this stop is a custom place rather than an Apple Maps POI.
    private func getCustomMKMapItem() -> MKMapItem {
        let location = CLLocation(latitude: self.latitude, longitude: self.longitude)
        let address = self.fullAddress.flatMap { full in
            MKAddress(fullAddress: full, shortAddress: self.shortAddress)
        }

        let item = MKMapItem(location: location, address: address)
        item.phoneNumber = self.phoneNumber
        item.url = self.url

        return item
    }

    // MARK: - Check the Waypoint
    
    /// Requires the user to be within `radius` meters of the waypoint to check it.
    func requireArrival(within radius: Double = 100) {
        checkRadius = radius
        location = LocationCondition(latitude: latitude, longitude: longitude, radius: radius)
    }

    /// Saves the checked status after confirming the user is within `checkRadius` of this stop.
    func check() async throws {
        guard !isChecked else { return }
        var arrival = LocationCondition(latitude: latitude, longitude: longitude, radius: checkRadius)
        try await arrival.check()
        try saveCheckStatus(true, location: arrival)
    }

    private func saveCheckStatus(_ isChecked: Bool, location: LocationCondition?) throws {
        let previousStatus = self.isChecked
        let previousLocation = self.location
        self.isChecked = isChecked
        self.location = location
        do {
            try modelContext?.save()
        } catch {
            self.isChecked = previousStatus
            self.location = previousLocation
            throw error
        }
    }
}



