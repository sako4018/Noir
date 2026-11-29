import SwiftUI
import UIKit

/// Approved colors (DECISIONS.md, section 3). Each color has a dark and a light value.
enum NoirColor {
    static let background    = adaptive(dark: 0x000000, light: 0xF3F5F9)
    static let surface       = adaptive(dark: 0x1A1A1C, light: 0xFFFFFF)
    static let tile          = adaptive(dark: 0x1A1A1C, light: 0xEEF2F8)
    static let sheet         = adaptive(dark: 0x151517, light: 0xFFFFFF)
    static let textPrimary   = adaptive(dark: 0xFFFFFF, light: 0x0E1B3D)
    static let textSecondary = adaptive(dark: 0x8E8E93, light: 0x5B6478)
    static let accent        = adaptive(dark: 0x2F6BFF, light: 0x1A4FB0)
    static let income        = adaptive(dark: 0x9BF0B8, light: 0x1E7F53)
    /// PROPOSED, not yet approved: losses in the stock simulator.
    static let loss          = adaptive(dark: 0xFF8A80, light: 0xB3261E)
    static let divider       = adaptive(dark: 0x2A2A2E, light: 0xE2E5EC)

    private static func adaptive(dark: UInt32, light: UInt32) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }
}
