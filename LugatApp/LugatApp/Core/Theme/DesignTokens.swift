import SwiftUI

/// Shared spacing, corner-radius, and type constants for a consistent look.
enum DesignTokens {
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Radius {
        static let card: CGFloat = 20
        static let button: CGFloat = 14
        static let chip: CGFloat = 8
    }
}

extension Color {
    /// The page background (warm paper in light, near-black in dark).
    static let canvas = Color("Canvas")
    /// Raised card surface.
    static let cardBackground = Color("CardBackground")
}

extension Font {
    /// Serif headword styling — a literary touch, using the system serif face
    /// so nothing needs bundling and Dynamic Type still scales it.
    static func headword(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif).weight(.bold)
    }
}
