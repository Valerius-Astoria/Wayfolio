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
nonisolated enum AdventureType: Int, Codable, Comparable, CaseIterable {
    // Used to display types in a consistent order.
    static func < (lhs: AdventureType, rhs: AdventureType) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    case novel = 0, movie, anime, manga

    /// The display name, icon, and color for this type.
    var label: IconLabel {
        switch self {
        case .novel: IconLabel(name: String(appLocalized: "Novel"), icon: "book.closed.fill", color: .wayfolioInk)
        case .movie: IconLabel(name: String(appLocalized: "Movie"), icon: "film.fill", color: .wayfolioCrimson)
        case .anime: IconLabel(name: String(appLocalized: "Anime"), icon: "play.tv.fill", color: .wayfolioTeal)
        case .manga: IconLabel(name: String(appLocalized: "Manga"), icon: "book.pages.fill", color: .wayfolioAmber)
        }
    }
}

nonisolated struct IconLabel: Hashable {
    var name: String
    var icon: String
    var color: Color = .accentColor
}

// MARK: - Palette

extension Color {
    /// Novel: deep ink blue, like a printed page.
    static let wayfolioInk = Color(light: 0x3A4FC7, dark: 0x7C8CFF)
    /// Movie: cinema-curtain crimson.
    static let wayfolioCrimson = Color(light: 0xC8323C, dark: 0xFF6B73)
    /// Anime: fresh teal, far from the warm colors.
    static let wayfolioTeal = Color(light: 0x0E9F95, dark: 0x3FD6C9)
    /// Manga: warm newsprint amber.
    static let wayfolioAmber = Color(light: 0xD98A0B, dark: 0xFFB84A)

    /// Creates a color that adapts between light and dark appearance from hex values.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
