import SwiftUI
import CoreText

/// Approved type scale T1 "calm" (DECISIONS.md, section 2a). Font: Sofia Sans.
/// `relativeTo` lets the sizes grow with the user's Dynamic Type setting.
enum NoirFont {
    static let family = "Sofia Sans"

    static let amount      = Font.custom(family, size: 40, relativeTo: .largeTitle).weight(.medium)
    static let screenTitle = Font.custom(family, size: 28, relativeTo: .title).weight(.semibold)
    static let section     = Font.custom(family, size: 20, relativeTo: .title3).weight(.semibold)
    static let body        = Font.custom(family, size: 17, relativeTo: .body)
    static let secondary   = Font.custom(family, size: 14, relativeTo: .subheadline)
    static let label       = Font.custom(family, size: 12, relativeTo: .caption).weight(.medium)

    /// Registers the bundled font files once at app start (Marcellus is for the name on the card).
    static func register() {
        for file in ["SofiaSans", "Marcellus-Regular", "Michroma-Regular"] {
            guard let url = Bundle.main.url(forResource: file, withExtension: "ttf") else {
                print("Noir: \(file).ttf not found in bundle")
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                print("Noir: font registration failed: \(String(describing: error?.takeRetainedValue()))")
            }
        }
    }
}
