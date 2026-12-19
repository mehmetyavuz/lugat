import SwiftUI

/// Direction A on the watch: the paper turns into a dark page. Fixed colors,
/// not the phone's asset catalog, because watchOS has a single (dark)
/// appearance. Values come from the dark column of the phone palette.
enum WatchPalette {
    /// Ivory text and strong rules.
    static let ink = Color(red: 0xED / 255, green: 0xE6 / 255, blue: 0xD6 / 255)
    /// Secondary text.
    static let lead = Color(red: 0xA8 / 255, green: 0x9F / 255, blue: 0x8D / 255)
    /// Example sentences, a touch softer than ink.
    static let exampleInk = Color(red: 0xCF / 255, green: 0xC6 / 255, blue: 0xB4 / 255)
    /// Dotted leaders between rows.
    static let leader = Color(red: 0x5A / 255, green: 0x53 / 255, blue: 0x46 / 255)
    /// The cherry accent, lightened for a black screen.
    static let cherry = Color(red: 0xE0 / 255, green: 0x8A / 255, blue: 0x7E / 255)
    /// Warm dark page behind the Smart Stack widget (paper glares at night).
    static let stackPage = Color(red: 0x2A / 255, green: 0x25 / 255, blue: 0x1D / 255)
}

/// The watch uses one family: Source Serif 4, Semibold for headings and
/// Regular for text. Playfair's thin hairlines break up at watch sizes.
extension Font {
    static func watchSerif(_ size: CGFloat, weight: Typeface = .text, relativeTo style: Font.TextStyle = .body) -> Font {
        .lugat(weight, size, relativeTo: style)
    }
}
