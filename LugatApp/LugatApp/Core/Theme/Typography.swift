import SwiftUI
import UIKit

/// Direction A type: Playfair Display for headwords and titles, Source Serif 4
/// for everything you read. Both ship in the bundle (SIL OFL, see
/// Resources/Fonts) as variable fonts; their named instances are addressed by
/// PostScript name. Every style scales with Dynamic Type via `relativeTo:`.
///
/// If a font ever fails to register, the system serif (New York) stands in, so
/// the app never shows a fallback sans by accident.
enum Typeface: String {
    case displayBlack = "PlayfairDisplayRoman-Black"
    case displayBold = "PlayfairDisplayRoman-Bold"
    case displayMedium = "PlayfairDisplayRoman-Medium"
    case text = "SourceSerif4Roman-Regular"
    case textSemibold = "SourceSerif4Roman-SemiBold"
    case textItalic = "SourceSerif4Italic-Italic"

    fileprivate var isAvailable: Bool {
        Self.available.contains(self)
    }

    private static let available: Set<Typeface> = Set(
        [Typeface.displayBlack, .displayBold, .displayMedium, .text, .textSemibold, .textItalic]
            .filter { UIFont(name: $0.rawValue, size: 12) != nil }
    )

    fileprivate var fallback: Font.Weight {
        switch self {
        case .displayBlack: .black
        case .displayBold: .bold
        case .displayMedium: .medium
        case .text, .textItalic: .regular
        case .textSemibold: .semibold
        }
    }
}

extension Font {
    /// A bundled face at `size` points, scaling with the `relativeTo` text style.
    static func lugat(_ face: Typeface, _ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        if face.isAvailable {
            return .custom(face.rawValue, size: size, relativeTo: style)
        }
        let fallback = Font.system(style, design: .serif).weight(face.fallback)
        return face == .textItalic ? fallback.italic() : fallback
    }

    // MARK: Named roles (sizes from the A design board)

    /// Headword on the entry page (68 pt Black).
    static let headword = lugat(.displayBlack, 68, relativeTo: .largeTitle)
    /// App title "Lügat" (34 pt Black).
    static let appTitle = lugat(.displayBlack, 34, relativeTo: .largeTitle)
    /// Word of the day (44 pt Black).
    static let featureWord = lugat(.displayBlack, 44, relativeTo: .largeTitle)
    /// Suggestion rows (24 pt Medium).
    static let suggestion = lugat(.displayMedium, 24, relativeTo: .title2)
    /// Favorite / history rows (19 pt Medium).
    static let wordRow = lugat(.displayMedium, 19, relativeTo: .body)
    /// Meaning numbers (26 pt Black).
    static let meaningNumber = lugat(.displayBlack, 26, relativeTo: .title2)
    /// Definition text (18 pt).
    static let definition = lugat(.text, 18, relativeTo: .body)
    /// Example sentences (16 pt Italic).
    static let example = lugat(.textItalic, 16, relativeTo: .callout)
    /// Small-caps style labels (11 pt Semibold, tracked, uppercase).
    static let label = lugat(.textSemibold, 11, relativeTo: .caption2)
}
