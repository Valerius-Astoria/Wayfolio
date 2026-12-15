//
//  Adventure.swift
//  Wayfolio
//
//  Created by ZAKA on 11/20/26.
//

import CoreLocation
import SwiftData
import SwiftUI

/// A multi-day trip, split into routes that each hold the waypoints to visit and the legs between them.
@Model nonisolated class Adventure: SyncModel {
    var syncState: SyncState = SyncState.dirty
    var remoteVersion: Int64?
    var deletedAt: Date?
    var mutationID = UUID()
    var fingerprint: String?
    /// The payload last confirmed by the server, the base for merging concurrent edits.
    var syncBase: Data?
    var progressBase: Data?
    var publishedVersion: UUID?
    @Attribute(.externalStorage) var publication: Data?
    var progressVersion: Int64?
    var progressMutation = UUID()
    var progressFingerprint: String?
    var progressDirty = true

    // MARK: Content related data
    var title: String
    var subtitle: String?
    var intro: String
    var status: Status
    var dayCount: Int = 1
    var isPublished: Bool = false
    
    /// Derived from the last line of `intro` (see `splitIntro(_:)`). Edit the intro, not this array.
    var tags: [String] { Self.splitIntro(intro).tags }
    var advisories: [Advisory] = []
    var types: [AdventureType] = []
    
    // MARK: Swift Data related data
    @Attribute(.externalStorage)
    var cover: Data?
    @Relationship(deleteRule: .cascade, inverse: \Route.adventure)
    var allRoutes: [Route] = []
    var routes: [Route] {
        get { allRoutes.filter { $0.deletedAt == nil } }
        set { allRoutes = newValue + allRoutes.filter { $0.deletedAt != nil } }
    }
    /// Creator created or published the adventure.
    var creator: User
    /// Owner created or added the adventure.
    var owner: User
    
    // MARK: Database related data
    var id: UUID = UUID()
    /// If the adventure is copied from a public adventure, the original's id will be recordeed.
    var sourceAdventureId: UUID?
    /// The date of the creation or addition of the adventure, depending on the source of the adventure.
    var addedAt: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast

    init(title: String,
         subtitle: String?,
         intro: String,
         types: [AdventureType] = [],
         cover: Data? = nil,
         dayCount: Int = 1,
         owner: User,
         creator: User,) {
        self.title = title
        self.subtitle = subtitle
        self.intro = intro
        self.types = types
        self.cover = cover
        self.dayCount = min(Self.maxDays, max(1, dayCount)) // Ensures dayCount ranges between 1 and `maxDays`.
        self.owner = owner
        self.creator = creator
        self.status = .notStarted
        self.isPublished = false
        self.addedAt = Date.now
        self.updatedAt = Date.now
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

    /// A copy added from someone else's adventure. Copies cannot be edited or published.
    var isCopy: Bool { sourceAdventureId != nil }

    /// The creator can edit the original.
    var canEdit: Bool { deletedAt == nil && !isCopy && owner.isLocal && creator === owner }
    
    /// Whether the adventure has enough content to publish, and it is not a copy.
    var canPublish: Bool {
        guard canEdit, owner.uid != nil else { return false }
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        if intro.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return false }
        if cover == nil || cover?.isEmpty == true { return false }
        if types.isEmpty { return false }
        if routes.isEmpty { return false }
        if orderedRoutes.contains(where: { $0.waypoints.count < 2 }) { return false }
        return true
    }

    /// Whether the user has begun this adventure and has not finished or stopped it.
    var isStarted: Bool { status == .started }

    /// Only when all waypoints are checked, the adventure can be marked as completed by user.
    var areAllWaypointsChecked: Bool {
        let waypoints = orderedWaypoints
        return !waypoints.isEmpty && waypoints.allSatisfy(\.isChecked)
    }
    
    /// The first stop that has not been checked, in day, route, and visit order.
    var nextUncheckedWaypoint: Waypoint? {
        orderedWaypoints.first { !$0.isChecked }
    }

    /// Restarts a completed adventure if new waypoints are added to it.
    func demoteIfIncomplete() {
        guard status == .completed, !areAllWaypointsChecked else { return }
        status = .started
        save()
    }
    
    /// Call this function when the modification happens outside of the class.
    func noteModification() {
        updatedAt = .now
    }

    // MARK: - Tags

    /// Splits `intro` into its body and the tags on its last line.
    ///
    /// The last non-blank line counts as the tag line only when every word on it starts with `#`
    /// (like `#hiking #tokyo`). Tags are stored without the `#`, without duplicates, in order.
    static func splitIntro(_ intro: String) -> (body: String, tags: [String]) {
        var lines = intro.components(separatedBy: .newlines)
        while let last = lines.last, last.trimmingCharacters(in: .whitespaces).isEmpty {
            lines.removeLast()
        }
        guard let last = lines.last else { return ("", []) }

        let words = last.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty, words.allSatisfy({ $0.hasPrefix("#") && $0.count > 1 }) else {
            return (lines.joined(separator: "\n"), [])
        }

        var seen = Set<String>()
        let tags = words.map { String($0.dropFirst()) }.filter { seen.insert($0.lowercased()).inserted }
        lines.removeLast()
        return (lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines), tags)
    }

    /// The introduction without its tag line, for display.
    var introBody: String { Self.splitIntro(intro).body }

    /// Changes the modification time and saves the adventure in model context.
    private func save() {
        updatedAt = .now
        try? modelContext?.save()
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

    /// Queues a release of the adventure as it is now, when `canPublish` is true.
    ///
    /// The snapshot is stored locally, so later edits stay private until the next Publish Update.
    /// `isPublished` turns true only after the sync engine uploads the release.
    /// - Returns: `true` when the release was queued.
    @discardableResult
    func publish() -> Bool {
        guard canPublish else { return false }
        guard let snapshot = try? Release(self).encoded() else { return false }
        publication = snapshot
        save()
        return true
    }

    /// A Publish or Publish Update request is waiting to upload.
    var isPublicationPending: Bool { publication.map { !$0.isEmpty } ?? false }

    /// Queues removal from Search. Copies others already added are unaffected.
    func unpublish() {
        guard canEdit, owner.uid != nil else { return }
        publication = Data()
        save()
    }

    /// Enables swipe-to-delete on
    func deleteAdvisories(at offsets: IndexSet) {
        guard canEdit else { return }
        advisories.remove(atOffsets: offsets)
        renumberNotes()
        save()
    }

    /// Reorders notes and rewrites each note's `order` (0-based).
    func moveNotes(from source: IndexSet, to destination: Int) {
        guard canEdit else { return }
        advisories.move(fromOffsets: source, toOffset: destination)
        renumberNotes()
        save()
    }

    /// Sets each note's `order` to its current index in `notes`.
    private func renumberNotes() {
        for index in advisories.indices {
            advisories[index].order = index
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
        guard canEdit else { return }
        let newCount = min(Self.maxDays, max(1, count))
        guard newCount != dayCount else { return }
        // Adventurs in days after `newCount` will bed appended to the list of routes in  day `newCount`. 所在天数的路线列表的最后。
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
            name: String(appLocalized: "New Route"),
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
        guard canEdit else { return }
        guard (1...dayCount).contains(day), route.day != day else { return }
        let destinationOrder = (routes(on: day).map(\.order).max() ?? -1) + 1
        route.day = day
        route.order = destinationOrder
        save()
    }
    
    /// Deletes `doomedRoutes`, along with their waypoints and legs.
    func delete(_ doomedRoutes: [Route]) {
        guard canEdit else { return }
        for route in doomedRoutes {
            route.tombstone()
        }
        demoteIfIncomplete()
        save()
    }

    // MARK: - Search

    /// Finds the adventures that match `query`.
    ///
    /// Matching ignores case and diacritics. An adventure matches when the query is found in its
    /// title, one of its tags, one of its types, or its creator's nickname.
    /// Results are ranked by where the match was found (see `searchRank(for:)`).
    /// Adventures with the same rank are sorted by title.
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
                return lhs.adventure.title.localizedStandardCompare(rhs.adventure.title) == .orderedAscending
            }
            .map(\.adventure)
    }

    /// - Returns: `0` for a title match, `1` for a tag match, `2` for a type match,
    ///   `3` for a creator match, or `nil` if nothing matches. Lower is better.
    private func searchRank(for query: String) -> Int? {
        // "#tokyo" should find the tag "tokyo", since tags are stored without the "#".
        let tagQuery = query.hasPrefix("#") ? String(query.dropFirst()) : query

        if title.localizedStandardContains(query) { return 0 }

        if !tagQuery.isEmpty, tags.contains(where: { $0.localizedStandardContains(tagQuery) }) { return 1 }

        if types.contains(where: { $0.label.name.localizedStandardContains(query) }) { return 2 }

        if creator.nickname.localizedStandardContains(query) { return 3 }

        return nil
    }

    // MARK: - Copying

    /// A new adventure owned by `owner`, with the same routes, waypoints, legs, and clues.
    /// Checked progress is reset so the copy starts unplayed.
    func copied(for owner: User) -> Adventure {
        let copy = Adventure(
            title: title,
            subtitle: subtitle,
            intro: intro,
            types: types,
            cover: cover,
            dayCount: dayCount,
            owner: owner,
            creator: creator
        )
        copy.sourceAdventureId = id
        copy.publishedVersion = publishedVersion
        copy.advisories = advisories.map { Advisory(order: $0.order, icon: $0.icon, body: $0.body) }

        var copiedRoutes: [Route] = []
        for route in orderedRoutes {
            let routeCopy = Route(
                name: route.title,
                brief: route.subtitle,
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
                waypointCopy.sourceID = waypoint.id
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
                    let cloned = Clue(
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
                    cloned.sourceID = clue.id
                    return cloned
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
nonisolated struct Advisory: Codable, Identifiable {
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
            case .weather: String(appLocalized: "Weather")
            case .food: String(appLocalized: "Food")
            case .money: String(appLocalized: "Money")
            case .travel: String(appLocalized: "Travel")
            case .others: String(appLocalized: "Other")
            }
        }
    }
}

/// The user's progress through an adventure.
///
/// Stored in SwiftData by raw value, so renaming a case breaks existing data.
nonisolated enum Status: String, Codable, CaseIterable {
    case notStarted, started, ended, completed

    var title: LocalizedStringKey {
        switch self {
        case .notStarted: "Not Started"
        case .started: "In Progress"
        case .ended: "Ended"
        case .completed: "Completed"
        }
    }
}
