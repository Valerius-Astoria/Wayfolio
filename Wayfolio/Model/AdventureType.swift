//
//  AdventureType.swift
//  Wayfolio
//
//  Created by ZAKA on 11/22/26.
//

import Foundation
import SwiftUI

/// A category of adventure. An adventure can have several types.
///
/// Stored in SwiftData by raw value, so don't reorder or remove existing cases once real data exists.
/// Sorting follows the raw value.
enum AdventureType: Int, Codable, Comparable, CaseIterable {
    // Used to display types in a consistent order. 
    static func < (lhs: AdventureType, rhs: AdventureType) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    case hiking = 0, cityWalk, festival, pilgrimage

    /// The display name, icon, and color for this type.
    var label: IconLabel {
        switch self {
        case .hiking:     IconLabel(name: String(localized: "Hiking"), icon: "figure.hiking", color: .green)
        case .cityWalk:   IconLabel(name: String(localized: "City Walk"), icon: "building.2.fill", color: .orange)
        case .festival:   IconLabel(name: String(localized: "Festival"), icon: "party.popper.fill", color: .pink)
        case .pilgrimage: IconLabel(name: String(localized: "Pilgrimage"), icon: "book.pages.fill", color: .indigo)
        }
    }
}

struct IconLabel: Hashable {
    var name: String
    var icon: String
    var color: Color = .accentColor
}
