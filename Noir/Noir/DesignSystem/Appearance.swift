import SwiftUI

/// Theme choice stored with @AppStorage("appearance"). Default: dark (the approved main theme).
enum Appearance: String, CaseIterable, Identifiable {
    case dark, light, system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: return "Тъмна"
        case .light: return "Светла"
        case .system: return "Като телефона"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}
