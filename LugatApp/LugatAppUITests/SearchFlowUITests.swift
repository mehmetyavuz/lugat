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
}
