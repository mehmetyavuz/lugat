import XCTest

/// End-to-end check of the Phase 2 done-criteria: typing filters live and
/// selecting a word navigates to its detail screen.
final class SearchFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTypingFiltersAndSelectingNavigatesToDetail() throws {
        let app = XCUIApplication()
        app.launch()

        let searchField = app.textFields["searchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 10), "search field should appear")
        searchField.tap()
        searchField.typeText("kita")

        // Live prefix results: the exact word "kitap" should surface.
        let kitapCell = app.staticTexts["kitap"]
        XCTAssertTrue(kitapCell.waitForExistence(timeout: 5), "typing 'kita' should list 'kitap'")

        kitapCell.tap()

        // Detail screen pushes (its back button returns to "Lügat").
        XCTAssertTrue(
            app.navigationBars.buttons["Lügat"].waitForExistence(timeout: 5),
            "tapping a result should navigate to the entry detail"
        )
        // The detail loads the real graph — kitap's first meaning is present.
        let firstMeaning = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", "Ciltli veya ciltsiz")
        ).firstMatch
        XCTAssertTrue(firstMeaning.waitForExistence(timeout: 5), "detail should render meanings")
    }

    @MainActor
    func testWordOfTheDayCardNavigatesToDetail() throws {
        let app = XCUIApplication()
        app.launch()

        let card = app.buttons
            .containing(NSPredicate(format: "label CONTAINS %@", "GÜNÜN KELİMESİ"))
            .firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "word of the day card should show on launch")
        card.tap()

        // Navigated off the search screen into an entry detail.
        XCTAssertTrue(
            app.navigationBars.buttons["Lügat"].waitForExistence(timeout: 5),
            "tapping the word of the day should open its entry detail"
        )
    }

    @MainActor
    func testFavoritingFromDetailShowsInFavoritesSection() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting"]
        app.launch()

        let searchField = app.textFields["searchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 10))
        searchField.tap()
        searchField.typeText("kitap")
        let kitapCell = app.staticTexts["kitap"]
        XCTAssertTrue(kitapCell.waitForExistence(timeout: 5))
        kitapCell.tap()

        // Favorite it from the detail toolbar.
        let addButton = app.buttons["Favorilere ekle"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()
        XCTAssertTrue(
            app.buttons["Favorilerden çıkar"].waitForExistence(timeout: 3),
            "star should flip to the 'remove' state after favoriting"
        )

        // Back to search, clear the query to reveal the idle favorites section.
        app.navigationBars.buttons["Lügat"].tap()
        app.buttons["Aramayı temizle"].tap()

        XCTAssertTrue(app.staticTexts["FAVORİLER"].waitForExistence(timeout: 5),
                      "favorites section should appear")
        // Word rows are plain buttons (no list chevron), labelled by the word.
        let favoriteRow = app.buttons["kitap"].firstMatch
        XCTAssertTrue(favoriteRow.waitForExistence(timeout: 3),
                      "favorited word should be listed")

        // Swipe-delete the favorite (the word also appears under Geçmiş now, so
        // target the first match — the Favoriler row renders above it).
        favoriteRow.swipeLeft()
        // The app's development language is Turkish, so the system swipe
        // action reads "Sil".
        let delete = app.buttons["Sil"]
        XCTAssertTrue(delete.waitForExistence(timeout: 3), "swipe should offer the Turkish delete action")
        delete.tap()
        XCTAssertTrue(app.staticTexts["FAVORİLER"].waitForNonExistence(timeout: 5),
                      "favorites section should disappear once empty")
    }

    @MainActor
    func testViewingAWordRecordsItInHistory() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting"]
        app.launch()

        // View an entry.
        let searchField = app.textFields["searchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 10))
        searchField.tap()
        searchField.typeText("kitap")
        let kitapCell = app.staticTexts["kitap"]
        XCTAssertTrue(kitapCell.waitForExistence(timeout: 5))
        kitapCell.tap()
        XCTAssertTrue(app.navigationBars.buttons["Lügat"].waitForExistence(timeout: 5))

        // Back to the idle screen: the word shows under "Geçmiş".
        app.navigationBars.buttons["Lügat"].tap()
        app.buttons["Aramayı temizle"].tap()

        XCTAssertTrue(app.staticTexts["GEÇMİŞ"].waitForExistence(timeout: 5),
                      "history section should appear after viewing a word")
        XCTAssertTrue(app.buttons["kitap"].firstMatch.waitForExistence(timeout: 3),
                      "viewed word should be listed in history")

        // Clear all wipes it.
        app.buttons["Temizle"].tap()
        app.buttons["Geçmişi temizle"].tap()
        XCTAssertTrue(app.staticTexts["GEÇMİŞ"].waitForNonExistence(timeout: 5),
                      "history section should disappear after clearing")
    }

    @MainActor
    func testTappingProverbOpensProverbDetail() throws {
        let app = XCUIApplication()
        app.launch()

        let searchField = app.textFields["searchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 10))
        searchField.tap()
        searchField.typeText("kitap")

        let kitapCell = app.staticTexts["kitap"]
        XCTAssertTrue(kitapCell.waitForExistence(timeout: 5))
        kitapCell.tap()

        // Scroll the proverbs section into view, then tap a proverb.
        let proverbRow = app.staticTexts["kitabı kapamak"]
        var attempts = 0
        while !proverbRow.isHittable && attempts < 10 {
            app.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(proverbRow.waitForExistence(timeout: 3), "proverbs section should list the proverb")
        proverbRow.tap()

        // The dedicated proverb detail shows the proverb's own meaning.
        XCTAssertTrue(
            app.staticTexts["herhangi bir konu ile ilgiyi kesmek"].waitForExistence(timeout: 5),
            "proverb detail should show the proverb's meaning"
        )
    }
}
