import Foundation

/// The app's URL scheme, used by widgets to open a word:
/// `lugat://kelime/<percent-encoded headword>`.
enum DeepLink {
    static let scheme = "lugat"
    private static let entryHost = "kelime"

    /// A URL that opens `headword`'s entry.
    static func entryURL(for headword: String) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = entryHost
        components.path = "/" + headword
        // URLComponents percent-encodes spaces and non-ASCII letters in the path.
        return components.url ?? URL(string: "\(scheme)://")!
    }

    /// The headword a URL asks to open, or nil if it is not an entry link.
    static func headword(from url: URL) -> String? {
        guard url.scheme == scheme,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.host == entryHost
        else { return nil }
        let word = String(components.path.dropFirst())
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return word.isEmpty ? nil : word
    }
}
