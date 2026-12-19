import Foundation
import Testing
@testable import LugatApp

@Suite struct DeepLinkTests {
    @Test(arguments: ["kitap", "gönül", "kitap kurdu", "İstanbul", "âciz", "kitaba (veya kitabına) uydurmak"])
    func entryURLRoundTrips(_ word: String) throws {
        let url = DeepLink.entryURL(for: word)
        #expect(url.scheme == "lugat")
        #expect(DeepLink.headword(from: url) == word)
    }

    @Test func rejectsOtherLinks() throws {
        #expect(DeepLink.headword(from: try #require(URL(string: "https://kelime/kitap"))) == nil)
        #expect(DeepLink.headword(from: try #require(URL(string: "lugat://baska/kitap"))) == nil)
        #expect(DeepLink.headword(from: try #require(URL(string: "lugat://kelime/"))) == nil)
    }
}

@Suite struct AppResourcesTests {
    @Test func findsBundledDatabaseAndFonts() {
        #expect(AppResources.url(forResource: "gts", withExtension: "sqlite3") != nil)
        for file in AppResources.fontFiles {
            let name = (file as NSString).deletingPathExtension
            #expect(AppResources.url(forResource: name, withExtension: "ttf") != nil, "\(file)")
        }
    }

    @Test func appIsNotAnExtension() {
        #expect(!AppResources.isAppExtension)
        #expect(AppResources.appBundle == Bundle.main)
    }
}
