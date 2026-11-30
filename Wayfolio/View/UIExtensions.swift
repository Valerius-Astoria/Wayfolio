//
//  UIExtensions.swift
//  Wayfolio
//
//  Created by ZAKA on 11/24/26.
//

import SwiftUI
import MapKit

/// An SF Symbol offered in `IconMenu`.
protocol IconPickable: Identifiable, Hashable {
    var iconName: String { get }
    var title: String { get }
}

extension EnvironmentValues {
    /// The sheet `NavigationStack` currently on screen (Map tab or User tab).
    @Entry var sheetPath: Binding<NavigationPath> = .constant(NavigationPath())
    /// Which tab owns `sheetPath`, so unsubmitted drafts are discarded on the right stack.
    @Entry var sheetStack: SheetStack = .map
}

extension Image {
    func thumbnailStyle(width: CGFloat = 54, height: CGFloat = 72, cornerRadius: CGFloat = 8) -> some View {
        self
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height)
            .clipShape(.rect(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
    }
}

extension View {
    /// Adventure, route, waypoint, clue, and place pages pushed from either sheet tab.
    func mapSheetDestinations() -> some View {
        self
            .navigationDestination(for: Adventure.self) { adventure in
                AdventureDetail(adventure: adventure)
            }
            .navigationDestination(for: Route.self) { route in
                RouteDetail(route: route)
            }
            .navigationDestination(for: Waypoint.self) { waypoint in
                WaypointDetail(waypoint: waypoint)
            }
            .navigationDestination(for: Clue.self) { clue in
                ClueDetail(clue: clue)
            }
            .navigationDestination(for: MKMapItem.self) { item in
                POIDetailView(item: item)
            }
    }
}


