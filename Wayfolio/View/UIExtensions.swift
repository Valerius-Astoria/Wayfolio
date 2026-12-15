//
//  UIExtensions.swift
//  Wayfolio
//
//  Created by ZAKA on 11/24/26.
//

import SwiftUI
import MapKit
import SwiftData

/// An SF Symbol offered in `IconMenu`.
nonisolated protocol IconPickable: Identifiable, Hashable {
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
            .navigationDestination(for: RoutePage.self) { page in
                RouteDestination(page: page)
            }
            .navigationDestination(for: Clue.self) { clue in
                ClueDetail(clue: clue)
            }
            .navigationDestination(for: MKMapItem.self) { item in
                POIDetailView(item: item)
            }
            .navigationDestination(for: PublicProfile.self) { profile in
                PublicProfileDestination(userID: profile.userID)
            }
            .navigationDestination(for: AuthorAdventuresPage.self) { page in
                AuthorAdventuresDestination(userID: page.userID)
            }
    }
}

private struct RouteDestination: View {
    let page: RoutePage

    var body: some View {
        switch page {
        case .route(let navigation):
            RouteDetail(route: navigation.route, navigation: navigation)
                .id(navigation.route.persistentModelID)
        case .waypoint(let navigation):
            if let waypoint = navigation.waypoint {
                WaypointDetail(waypoint: waypoint, navigation: navigation)
                    .id(waypoint.persistentModelID)
                    .sensoryFeedback(.selection, trigger: waypoint.persistentModelID)
            }
        }
    }
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}

extension LabelStyle where Self == TrailingIconLabelStyle {
    static var trailingIcon: TrailingIconLabelStyle { TrailingIconLabelStyle() }
}

