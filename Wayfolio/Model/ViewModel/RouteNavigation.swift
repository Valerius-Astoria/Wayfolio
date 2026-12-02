import Foundation
import Observation

/// Both pages share a selection so paging between stops preserves the sheet's navigation history.
@Observable
final class RouteNavigation: NSObject {
    private(set) var route: Route
    private(set) var waypoint: Waypoint?

    var neighbors: (previous: Waypoint?, next: Waypoint?) {
        guard let waypoint else { return (nil, nil) }
        let stops = waypoint.route.adventure.orderedWaypoints
        guard let index = stops.firstIndex(of: waypoint) else { return (nil, nil) }
        return (index > 0 ? stops[index - 1] : nil,
                index + 1 < stops.count ? stops[index + 1] : nil)
    }

    init(route: Route) {
        self.route = route
    }

    func select(_ waypoint: Waypoint) {
        route = waypoint.route
        self.waypoint = waypoint
    }
}

enum RoutePage: Hashable {
    case route(RouteNavigation)
    case waypoint(RouteNavigation)
}
