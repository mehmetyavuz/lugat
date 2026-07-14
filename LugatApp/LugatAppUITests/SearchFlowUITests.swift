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

        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 10), "search field should appear")
        searchField.tap()
        searchField.typeText("kita")

        // Live prefix results: the exact word "kitap" should surface.
        let kitapCell = app.staticTexts["kitap"]
        XCTAssertTrue(kitapCell.waitForExistence(timeout: 5), "typing 'kita' should list 'kitap'")

        kitapCell.tap()

        // Detail screen pushes with the headword as its title.
        XCTAssertTrue(
            app.navigationBars["kitap"].waitForExistence(timeout: 5),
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
    func testTappingProverbOpensProverbDetail() throws {
        let app = XCUIApplication()
        app.launch()

        let searchField = app.searchFields.firstMatch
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
