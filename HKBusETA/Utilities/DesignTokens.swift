import SwiftUI
import UIKit

/// Native semantic surfaces with the established coral and transit identity colors.
enum DesignTokens {
    // MARK: Colors

    /// Original Warm Coral. Operator route colors remain independent.
    static let ink = Color(red: 0.035, green: 0.115, blue: 0.17)
    static let accent = TransitBrand.coral
    /// The brand hue adjusted for readable text and filled native actions.
    static let action = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 0.34, green: 0.88, blue: 0.78, alpha: 1)
            : UIColor(red: 0, green: 0.39, blue: 0.36, alpha: 1)
    })
    /// Soft accent background for selections and badges.
    static let accentSoft = TransitBrand.softAccent
    /// Text/icon color on top of the accent.
    static let onAccent = Color.white

    // System group/label colors adapt to light, dark and accessibility contrast.
    static let background = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let surfaceMuted = Color(uiColor: .tertiarySystemGroupedBackground)
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
    static let textTertiary = Color(uiColor: .tertiaryLabel)
    static let divider = Color(uiColor: .separator)

    // Functional status tints
    static let success = Color(light: "2E8B57", dark: "4CD07D")
    static let warning = Color(light: "B26A00", dark: "FFB340")

    // MARK: Typography

    /// Rounded, tabular route and arrival numerals.
    static let displayNumerals = Font.system(.largeTitle, design: .rounded, weight: .bold)
    static let display = Font.system(.title, design: .default, weight: .bold)
    static let displaySmall = Font.system(.title2, design: .default, weight: .bold)

    static let heading = Font.headline
    static let subheading = Font.subheadline.weight(.medium)
    static let body = Font.body
    static let bodyMedium = Font.body.weight(.medium)
    static let caption = Font.caption
    static let captionMedium = Font.caption.weight(.medium)
    static let footnote = Font.footnote

    /// Monospaced digits for aligned ETA columns.
    static func tabular(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size >= 20 ? .title2 : (size >= 17 ? .headline : .subheadline),
                design: .rounded, weight: weight).monospacedDigit()
    }

    // MARK: Spacing (8pt grid)

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
    }

    // MARK: Radius

    enum Radius {
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 20
    }

    enum Layout {
        static let readableWidth: CGFloat = 960
        static let mapColumnBreakpoint: CGFloat = 720
        static let detailColumnWidth: CGFloat = 400
    }
}

// MARK: - Color helpers

extension Color {
    /// Hex value initializer, e.g. `Color(hex: 0xE85D3A)`.
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    /// Hex string initializer, e.g. `Color(hex: "E85D3A")`.
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    /// Adaptive light/dark color.
    init(light lightHex: String, dark darkHex: String) {
        self.init(uiColor: UIColor(
            light: UIColor(Color(hex: lightHex)),
            dark: UIColor(Color(hex: darkHex))
        ))
    }
}

extension UIColor {
    convenience init(light: UIColor, dark: UIColor) {
        self.init { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? dark : light
        }
    }
}
