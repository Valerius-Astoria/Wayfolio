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
    var status: Status
    var privacy: Privacy
    
    var notes: [Note] = []
    /// The categories the adventure belongs to, shown as icons. See `AdventureType.label`.
    var types: [AdventureType] = []

    /// The cover image, as JPEG data. Stored outside the database because it can be large.
    @Attribute(.externalStorage)
    var image: Data?
    /// The routes that make up the adventure, usually one per day. Deleting the adventure deletes them too.
    @Relationship(deleteRule: .cascade, inverse: \Route.adventure)
    var routes: [Route] = []
    /// The person who created and publishes this adventure. Copies keep the original creator.
    var creator: User
    /// The person who holds this adventure. A copy's owner is the user who added it.
    var owner: User
    /// How many days the adventure spans. Between 1 and `maxDays`.
    var dayCount: Int = 1
    /// Kept at the top of search results. Filters still hide it when it does not match.
    var isPinned: Bool = false
    /// When the adventure was created. Existing rows sort as the oldest.
    var addedAt: Date = Date.distantPast
    /// When the adventure was last changed. Existing rows sort as the oldest.
    var modifiedAt: Date = Date.distantPast
    /// Stable identity copied adventures point at through `sourceAdventureId`.
    var id: UUID = UUID()
    /// The adventure this copy was made from. Empty for an adventure the user created.
    var sourceAdventureId: UUID?

    /// The longest an adventure can last.
    static let maxDays = 7

    /// Records a change made outside this type, such as editing the title.
    func noteModification() {
        modifiedAt = .now
    }

    private func save() {
        modifiedAt = .now
        try? modelContext?.save()
    }

    init(name: String,
         brief: String?,
         intro: String,
         types: [AdventureType] = [],
         status: Status = .notStarted,
         image: Data? = nil,
         dayCount: Int = 1,
         owner: User,
         creator: User? = nil,
         privacy: Privacy = .isPrivate) {
        self.name = name
        self.brief = brief
        self.intro = intro
        self.status = status
        self.types = types
        self.image = image
        self.dayCount = min(Self.maxDays, max(1, dayCount)) // Ensures dayCount ranges from 1 to maxDays.
        self.owner = owner
        self.creator = creator ?? owner
        self.privacy = privacy
        let now = Date.now
        self.addedAt = now
        self.modifiedAt = now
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

    /// Whether this adventure is visible in Search.
    var isPublished: Bool { privacy == .isPublished }

    /// A copy added from someone else's adventure. Copies cannot be edited or published.
    var isCopy: Bool { sourceAdventureId != nil }

    /// The creator can edit and publish the original. A copy is play-only.
    var canEdit: Bool {
        !isCopy && creator.username == User.localUsername
    }

    /// Whether the user has begun this adventure and has not finished or stopped it.
    var isStarted: Bool { status == .stared }

    /// True when there is at least one stop and every stop has been checked in.
    var areAllWaypointsChecked: Bool {
        let waypoints = orderedWaypoints
        return !waypoints.isEmpty && waypoints.allSatisfy(\.isChecked)
    }

    /// A completed adventure goes back to started when a new unchecked stop appears.
    /// Checking the last stop does not complete the adventure; the user confirms that separately.
    func demoteIfIncomplete() {
        guard status == .completed, !areAllWaypointsChecked else { return }
        status = .stared
        save()
    }

    /// The first stop that has not been checked, in day, route, and visit order.
    var nextUncheckedWaypoint: Waypoint? {
        orderedWaypoints.first { !$0.isChecked }
    }

    /// Clears every stop and clue so the adventure can be played again.
    func resetProgress() {
        for waypoint in orderedWaypoints {
            waypoint.isChecked = false
            if var location = waypoint.location {
                location.isChecked = false
                waypoint.location = location
            }
            for clue in waypoint.clues {
                clue.isChecked = false
                if var location = clue.location {
                    location.isChecked = false
                    clue.location = location
                }
                if var photo = clue.photo {
                    photo.isChecked = false
                    clue.photo = photo
                }
                if var question = clue.question {
                    question.isChecked = false
                    question.response = nil
                    clue.question = question
                }
            }
        }
        status = .notStarted
        save()
    }

    // MARK: - Publishing

    /// Why this adventure cannot be published. Empty means it is ready.
    func publishBlockers() -> [PublishBlocker] {
        var blockers: [PublishBlocker] = []
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            blockers.append(.missingName)
        }
        if intro.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            blockers.append(.missingIntro)
        }
        if image == nil || image?.isEmpty == true {
            blockers.append(.missingCover)
        }
        if types.isEmpty {
            blockers.append(.missingTypes)
        }
        if routes.isEmpty {
            blockers.append(.missingRoutes)
        } else if orderedRoutes.contains(where: { $0.waypoints.count < 2 }) {
            blockers.append(.emptyRoute)
        }
        return blockers
    }

    /// Whether `publish()` would succeed.
    var canPublish: Bool { !isCopy && publishBlockers().isEmpty }

    /// Sets privacy to published if the adventure is complete and it is not a copy.
    ///
    /// - Returns: `nil` on success, or the blockers that prevented publishing.
    @discardableResult
    func publish() -> [PublishBlocker]? {
        let blockers = publishBlockers()
        guard !isCopy else { return blockers }
        guard blockers.isEmpty else { return blockers }
        privacy = .isPublished
        save()
        return nil
    }

    /// Hides the adventure from Search. Always allowed.
    func unpublish() {
        privacy = .isPrivate
        save()
    }

    func deleteNotes(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
        renumberNotes()
        save()
    }

    /// Reorders notes and rewrites each note's `order` (0-based).
    func moveNotes(from source: IndexSet, to destination: Int) {
        notes.move(fromOffsets: source, toOffset: destination)
        renumberNotes()
        save()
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
        save()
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
        save()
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
            name: String(localized: "New Route"),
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
        save()
        return route
    }

    /// Moves `route` to `day`, placing it after any routes already on that day.
    func move(_ route: Route, toDay day: Int) {
        guard (1...dayCount).contains(day), route.day != day else { return }
        let destinationOrder = (routes(on: day).map(\.order).max() ?? -1) + 1
        route.day = day
        route.order = destinationOrder
        save()
    }
    
    /// Deletes `doomedRoutes`, along with their waypoints and legs.
    func delete(_ doomedRoutes: [Route]) {
        routes.removeAll { doomedRoutes.contains($0) }
        for route in doomedRoutes {
            modelContext?.delete(route)
        }
        demoteIfIncomplete()
        save()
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

    // TODO: Fix the matching logic. 
    /// - Returns: `0` for a name match, `1` for a brief match, `2` for an intro match,
    ///   or `nil` if nothing matches. Lower is better.
    private func searchRank(for query: String) -> Int? {
        if name.localizedStandardContains(query) { return 0 }
        if brief?.localizedStandardContains(query) == true { return 1 }
        if intro.localizedStandardContains(query) { return 2 }
        return nil
    }

    // MARK: - Copying

    /// A new adventure owned by `owner`, with the same routes, waypoints, legs, and clues.
    /// Checked progress is reset so the copy starts unplayed.
    func copied(for owner: User) -> Adventure {
        let copy = Adventure(
            name: name,
            brief: brief,
            intro: intro,
            types: types,
            status: .notStarted,
            image: image,
            dayCount: dayCount,
            owner: owner,
            creator: creator,
            privacy: .isPrivate
        )
        copy.sourceAdventureId = id
        copy.notes = notes.map { Note(order: $0.order, icon: $0.icon, body: $0.body) }

        var copiedRoutes: [Route] = []
        for route in orderedRoutes {
            let routeCopy = Route(
                name: route.name,
                brief: route.brief,
                intro: route.intro,
                on: route.day,
                order: route.order,
                in: copy,
                defaultTransportType: route.defaultTransportType
            )

            var waypointByID: [PersistentIdentifier: Waypoint] = [:]
            var copiedWaypoints: [Waypoint] = []
            for waypoint in route.orderedWaypoints {
                let waypointCopy = Waypoint(
                    name: waypoint.name,
                    icon: waypoint.icon,
                    intro: waypoint.intro ?? "",
                    schedule: waypoint.schedule,
                    latitude: waypoint.latitude,
                    longitude: waypoint.longitude,
                    phoneNumber: waypoint.phoneNumber,
                    fullAddress: waypoint.fullAddress,
                    shortAddress: waypoint.shortAddress,
                    url: waypoint.url,
                    order: waypoint.order,
                    route: routeCopy
                )
                waypointCopy.poiIdentifier = waypoint.poiIdentifier
                waypointCopy.checkRadius = waypoint.checkRadius
                waypointCopy.hours = waypoint.hours
                if var location = waypoint.location {
                    location.isChecked = false
                    waypointCopy.location = location
                }

                waypointCopy.clues = waypoint.orderedClues.map { clue in
                    var location = clue.location
                    location?.isChecked = false
                    var photo = clue.photo
                    photo?.isChecked = false
                    var question = clue.question
                    question?.isChecked = false
                    question?.response = nil
                    return Clue(
                        clueName: clue.name,
                        brief: clue.brief,
                        detail: clue.detail,
                        icon: clue.icon,
                        location: location,
                        photo: photo,
                        question: question,
                        waypoint: waypointCopy,
                        order: clue.order
                    )
                }

                waypointByID[waypoint.persistentModelID] = waypointCopy
                copiedWaypoints.append(waypointCopy)
            }
            routeCopy.waypoints = copiedWaypoints

            routeCopy.pointLegs = route.orderedPointlegs.compactMap { leg in
                guard let start = waypointByID[leg.startingPoint.persistentModelID],
                      let end = waypointByID[leg.endPoint.persistentModelID] else { return nil }
                let legCopy = PointLeg(
                    startingPoint: start,
                    endPoint: end,
                    transportType: leg.transportType,
                    order: leg.order,
                    route: routeCopy
                )
                legCopy.expectedTravelTime = leg.expectedTravelTime
                legCopy.distance = leg.distance
                return legCopy
            }

            copiedRoutes.append(routeCopy)
        }
        copy.routes = copiedRoutes
        return copy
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
            case .weather: String(localized: "Weather")
            case .food: String(localized: "Food")
            case .money: String(localized: "Money")
            case .travel: String(localized: "Travel")
            case .others: String(localized: "Other")
            }
        }
    }
}

/// The user's progress through an adventure.
///
/// Stored in SwiftData by raw value, so renaming a case breaks existing data.
enum Status: String, Codable, CaseIterable {
    case notStarted, stared, ended, completed

    var title: LocalizedStringKey {
        switch self {
        case .notStarted: "Not Started"
        case .stared: "In Progress"
        case .ended: "Ended"
        case .completed: "Completed"
        }
    }
}

enum Privacy: String, Codable {
    case isPrivate, isPublished

    var title: LocalizedStringKey {
        switch self {
        case .isPublished: "Published"
        case .isPrivate: "Private"
        }
    }
}

/// A missing piece that blocks publishing an adventure.
enum PublishBlocker: Equatable {
    case missingName
    case missingIntro
    case missingCover
    case missingTypes
    case missingRoutes
    case emptyRoute

    var message: String {
        switch self {
        case .missingName: String(localized: "Add a title before you publish.")
        case .missingIntro: String(localized: "Write an introduction before you publish.")
        case .missingCover: String(localized: "Add a cover image before you publish.")
        case .missingTypes: String(localized: "Choose at least one type before you publish.")
        case .missingRoutes: String(localized: "Add at least one route before you publish.")
        case .emptyRoute: String(localized: "Each route needs at least two places before you publish.")
        }
    }
}
