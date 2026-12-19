import CoreText
import Foundation

/// Locates resources that ship once, in the app bundle, for both the app and
/// its extensions.
///
/// The dictionary database (24 MB) and the fonts are not copied into the
/// widget extension: an extension lives at `Lügat.app/PlugIns/X.appex` and
/// may read its containing app's bundle, so it looks there.
enum AppResources {
    /// The containing app's bundle: `Bundle.main` in the app, two levels up
    /// from the `.appex` in an extension.
    static let appBundle: Bundle = {
        let main = Bundle.main
        guard main.bundleURL.pathExtension == "appex" else { return main }
        let appURL = main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
        return Bundle(url: appURL) ?? main
    }()

    static var isAppExtension: Bool {
        Bundle.main.bundleURL.pathExtension == "appex"
    }

    /// URL of a bundled resource, preferring the current bundle and falling
    /// back to the containing app.
    static func url(forResource name: String, withExtension ext: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext)
            ?? appBundle.url(forResource: name, withExtension: ext)
    }

    /// Font files the app declares in `UIAppFonts`.
    static let fontFiles = [
        "PlayfairDisplay[wght].ttf",
        "SourceSerif4[opsz,wght].ttf",
        "SourceSerif4-Italic[opsz,wght].ttf",
    ]

    /// Registers the app's fonts for this process. The app gets them from
    /// `UIAppFonts`; an extension must call this once, before any view that
    /// uses `Font.lugat` is built.
    static func registerFontsForExtension() {
        guard isAppExtension else { return }
        for file in fontFiles {
            let name = (file as NSString).deletingPathExtension
            guard let url = url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
