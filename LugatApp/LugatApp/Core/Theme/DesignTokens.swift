import SwiftUI

/// Shared spacing and line constants for direction A, "Kâğıt ve Mürekkep":
/// a printed dictionary page — warm paper, ink, thin rules, one cherry accent.
enum DesignTokens {
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        /// Horizontal page margin, like a book's outer margin.
        static let page: CGFloat = 24
    }

    enum Radius {
        /// Printed elements are nearly square; keep corners barely softened.
        static let chip: CGFloat = 2
        static let button: CGFloat = 3
    }

    /// Minimum tappable height (Apple HIG).
    static let minTapHeight: CGFloat = 44
}

extension Color {
    /// The page background: warm paper (light) / night (dark).
    static let canvas = Color("Canvas")
    /// A raised sheet: slightly lighter paper, used for cards and chips.
    static let page = Color("Page")
    /// Primary text and strong rules.
    static let ink = Color("Ink")
    /// Secondary text ("kurşun", pencil lead).
    static let lead = Color("Lead")
    /// Hairline rules between blocks.
    static let rule = Color("Rule")
    /// Dotted leaders between list rows.
    static let leader = Color("Leader")
    /// Example sentences: a touch softer than ink.
    static let exampleInk = Color("ExampleInk")
    /// The single brand accent ("vişne", cherry). Same as the asset AccentColor.
    static let cherry = Color("AccentColor")
}
