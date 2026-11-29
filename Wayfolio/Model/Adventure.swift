//
//  Adventure.swift
//  Wayfolio
//
//  Created by ZAKA on 11/20/26.
//

import SwiftUI
import SwiftData
import CoreLocation

/// A multi-day trip, split into routes that each hold the waypoints to visit and the legs between them.
@Model class Adventure {
    var name: String
    var brief: String?
    var intro: String
    // TODO: Implement status changing and checking later. 
    var status: Status
    
    var notes: [Note] = []
    /// The categories the adventure belongs to, shown as icons. See `AdventureType.label`.
    var types: [AdventureType] = []

    /// The cover image, as JPEG data. Stored outside the database because it can be large.
    @Attribute(.externalStorage)
    var image: Data?
    /// The routes that make up the adventure, usually one per day. Deleting the adventure deletes them too.
    @Relationship(deleteRule: .cascade, inverse: \Route.adventure)
    var routes: [Route] = []
    /// How many days the adventure spans. Between 1 and `maxDays`.
    var dayCount: Int = 1

    /// The longest an adventure can last.
    static let maxDays = 7

    init(name: String,
         brief: String?,
         intro: String,
         types: [AdventureType] = [],
         status: Status = .notStarted,
         image: Data? = nil,
         dayCount: Int = 1) {
        self.name = name
        self.brief = brief
        self.intro = intro
        self.status = status
        self.types = types
        self.image = image
        self.dayCount = min(Self.maxDays, max(1, dayCount))
    }
    
    /// Every waypoint's location across all routes, for framing the map.
    var coordinates: [CLLocationCoordinate2D] {
        routes.flatMap(\.orderedWaypoints).map(\.coordinate)
    }

    /// Every waypoint across all routes, in day, route, and visit order.
    var orderedWaypoints: [Waypoint] {
        orderedRoutes.flatMap(\.orderedWaypoints)
    }

    /// Routes sorted by day, then by `order` within the day.
    var orderedRoutes: [Route] {
        routes.sorted {
            if $0.day != $1.day { return $0.day < $1.day }
            return $0.order < $1.order
        }
    }

    /// The total number of waypoints across all routes.
    var waypointCount: Int {
        routes.reduce(0) { $0 + $1.waypoints.count }
    }

    func deleteNotes(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
        renumberNotes()
        try? modelContext?.save()
    }

    /// Reorders notes and rewrites each note's `order` (0-based).
    func moveNotes(from source: IndexSet, to destination: Int) {
        notes.move(fromOffsets: source, toOffset: destination)
        renumberNotes()
        try? modelContext?.save()
    }

    /// Sets each note's `order` to its current index in `notes`.
    private func renumberNotes() {
        for index in notes.indices {
            notes[index].order = index
        }
    }

    /// The routes on `day`, sorted by `order`.
    func routes(on day: Int) -> [Route] {
        routes.filter { $0.day == day }
            .sorted { $0.order < $1.order }
    }

    /// Raises `dayCount` if existing routes sit on a later day (for stores created before `dayCount` was stored).
    func ensureDayCountCoversRoutes() {
        let occupied = min(Self.maxDays, routes.map(\.day).max() ?? 0)
        let needed = min(Self.maxDays, max(dayCount, occupied, 1))
        guard dayCount != needed else { return }
        dayCount = needed
        try? modelContext?.save()
    }

    /// Sets `dayCount` to `count`, clamped to 1...`maxDays`.
    ///
    /// Routes past the new last day are moved onto that day.
    func setDayCount(_ count: Int) {
        let newCount = min(Self.maxDays, max(1, count))
        guard newCount != dayCount else { return }
        if newCount < dayCount {
            var nextOrder = (routes(on: newCount).map(\.order).max() ?? -1) + 1
            for route in orderedRoutes where route.day > newCount {
                route.day = newCount
                route.order = nextOrder
                nextOrder += 1
            }
        }
        dayCount = newCount
        try? modelContext?.save()
    }

    /// Adds an empty route at the end of `day`. No waypoints are created.
    ///
    /// Appends to `routes` so the list updates immediately. Linking only through
    /// `Route`'s `adventure` inverse is not observed until SwiftData autosaves.
    @discardableResult
    func addRoute(on day: Int) -> Route {
        let day = min(max(1, day), max(dayCount, 1))
        let existing = routes(on: day)
        let route = Route(
            name: "New Route",
            brief: nil,
            intro: nil,
            on: day,
            order: (existing.map(\.order).max() ?? -1) + 1,
            in: self
        )
        if routes.contains(where: { $0 === route }) {
            routes = Array(routes)
        } else {
            routes.append(route)
        }
        try? modelContext?.save()
        return route
    }

    /// Moves `route` to `day`, placing it after any routes already on that day.
    func move(_ route: Route, toDay day: Int) {
        guard (1...dayCount).contains(day), route.day != day else { return }
        let destinationOrder = (routes(on: day).map(\.order).max() ?? -1) + 1
        route.day = day
        route.order = destinationOrder
        try? modelContext?.save()
    }
    
    /// Deletes `doomedRoutes`, along with their waypoints and legs.
    func delete(_ doomedRoutes: [Route]) {
        routes.removeAll { doomedRoutes.contains($0) }
        for route in doomedRoutes {
            modelContext?.delete(route)
        }
        try? modelContext?.save()
    }

    // MARK: - Search

    /// Finds the adventures that match `query`.
    ///
    /// Matching ignores case and diacritics. Results are ranked by where the match was found:
    /// name, then brief, then intro. Adventures with the same rank are sorted by name.
    /// - Returns: The matching adventures, or all of `adventures` if `query` is blank.
    static func search(query: String, in adventures: [Adventure]) -> [Adventure] {
          let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
          guard !query.isEmpty else { return adventures }

          let matches: [(adventure: Adventure, rank: Int)] = adventures.compactMap { adventure in
              guard let rank = adventure.searchRank(for: query) else { return nil }
              return (adventure, rank)
          }

          return matches
              .sorted { lhs, rhs in
                  if lhs.rank != rhs.rank { return lhs.rank < rhs.rank }
                  return lhs.adventure.name.localizedStandardCompare(rhs.adventure.name) == .orderedAscending
              }
              .map(\.adventure)
      }

    /// - Returns: `0` for a name match, `1` for a brief match, `2` for an intro match,
    ///   or `nil` if nothing matches. Lower is better.
    private func searchRank(for query: String) -> Int? {
        if name.localizedStandardContains(query) { return 0 }
        if brief?.localizedStandardContains(query) == true { return 1 }
        if intro.localizedStandardContains(query) { return 2 }
        return nil
    }
}

/// A short tip attached to an adventure.
struct Note: Codable, Identifiable {
    var id: UUID = UUID()
    /// Position in the adventure's notes list. Starts at 0.
    var order: Int = 0

    /// An SF Symbol name. See `Symbol`.
    var icon: String
    var body: String

    /// The symbols offered when picking a note's icon, with the name shown in the menu.
    enum Symbol: String, CaseIterable, Identifiable, IconPickable {
        case weather = "sun.rain.fill"
        case food = "fork.knife"
        case money = "dollarsign.circle"
        case travel = "bus.fill"
        case others = "info.circle"

        var id: String { rawValue }
        var iconName: String { rawValue }

        var title: String {
            switch self {
            case .weather: "Weather"
            case .food: "Food"
            case .money: "Money"
            case .travel: "Travel"
            case .others: "Others"
            }
        }
    }
}

/// The user's progress through an adventure.
///
/// Stored in SwiftData by raw value, so renaming a case breaks existing data.
enum Status: String, Codable {
    case notStarted, stared, ended, abondened
}
