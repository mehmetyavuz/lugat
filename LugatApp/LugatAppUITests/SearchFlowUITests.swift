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
        app.buttons["Vazgeç"].tap()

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
        app.buttons["Vazgeç"].tap()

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

    /// Voice search with a scripted recognizer (`-voiceScript`): saying a
    /// headword opens its entry.
    @MainActor
    func testSpeakingAHeadwordOpensIt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting", "-voiceScript", "kitap"]
        app.launch()

        let microphone = app.buttons["voiceSearchButton"]
        XCTAssertTrue(microphone.waitForExistence(timeout: 10), "the search line should have a microphone")
        XCTAssertEqual(microphone.label, "Sesli arama")
        microphone.tap()

        XCTAssertTrue(
            app.navigationBars.buttons["Lügat"].waitForExistence(timeout: 8),
            "saying an exact headword should open its entry"
        )
        let firstMeaning = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", "Ciltli veya ciltsiz")
        ).firstMatch
        XCTAssertTrue(firstMeaning.waitForExistence(timeout: 5))
    }

    /// Typing an inflection with no suggestions shows its dictionary form,
    /// which opens the entry.
    @MainActor
    func testTypingAnInflectionOffersItsRoot() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting"]
        app.launch()

        let searchField = app.textFields["searchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 10))
        searchField.tap()
        searchField.typeText("kitaplarımızdan")

        XCTAssertTrue(app.staticTexts["SÖZLÜK BİÇİMİ"].waitForExistence(timeout: 5),
                      "an inflection should show its dictionary form")
        let root = app.buttons["kitap. “kitaplarımızdan” kelimesinin sözlük biçimi."]
        XCTAssertTrue(root.waitForExistence(timeout: 3))
        root.tap()

        let firstMeaning = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", "Ciltli veya ciltsiz")
        ).firstMatch
        XCTAssertTrue(firstMeaning.waitForExistence(timeout: 5), "the root should open its entry")
    }

    /// Describing a word finds it from its definition.
    @MainActor
    func testDescribingAWordFindsIt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting"]
        app.launch()

        let searchField = app.textFields["searchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 10))
        searchField.tap()
        searchField.typeText("kalpte oluşan duyguların kaynağı")

        let hit = app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "gönül. Sevgi")).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 5), "the description should find gönül")
        hit.tap()

        XCTAssertTrue(app.navigationBars["gönül"].waitForExistence(timeout: 5)
            || app.staticTexts["gönül"].waitForExistence(timeout: 5), "the hit should open its entry")
    }

    /// Saying an inflection opens the entry of its root.
    @MainActor
    func testSpeakingAnInflectionOpensItsRoot() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting", "-voiceScript", "kitaplar"]
        app.launch()

        let microphone = app.buttons["voiceSearchButton"]
        XCTAssertTrue(microphone.waitForExistence(timeout: 10))
        microphone.tap()

        let firstMeaning = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", "Ciltli veya ciltsiz")
        ).firstMatch
        XCTAssertTrue(firstMeaning.waitForExistence(timeout: 8), "saying “kitaplar” should open “kitap”")
    }

    /// Saying something that isn't a headword leaves it in the field, with
    /// the suggestions under it.
    @MainActor
    func testSpeakingAPrefixLeavesItsSuggestions() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting", "-voiceScript", "kitapç"]
        app.launch()

        let microphone = app.buttons["voiceSearchButton"]
        XCTAssertTrue(microphone.waitForExistence(timeout: 10))
        microphone.tap()

        XCTAssertTrue(app.staticTexts["kitapçı"].waitForExistence(timeout: 8),
                      "the spoken text should list its suggestions")
        let searchField = app.textFields["searchField"]
        XCTAssertEqual(searchField.value as? String, "kitapç", "the spoken text should be in the field")
        XCTAssertTrue(microphone.waitForExistence(timeout: 1))
        XCTAssertEqual(microphone.label, "Sesli arama", "listening should have ended")
        XCTAssertFalse(app.navigationBars.buttons["Lügat"].exists, "no entry should open")
    }

    /// Every share button presents the system share sheet (`ShareButton`, not
    /// `ShareLink`), and closing it returns to a working page.
    @MainActor
    func testShareButtonsPresentAndDismissTheShareSheet() throws {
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

        // 1. The toolbar share button (the card image).
        let toolbarShare = app.navigationBars.buttons["Kart olarak paylaş"]
        XCTAssertTrue(toolbarShare.waitForExistence(timeout: 5), "detail toolbar should have a share button")
        toolbarShare.tap()
        assertShareSheetOpensAndCloses(in: app, from: "toolbar")
        XCTAssertTrue(app.buttons["Favorilere ekle"].isHittable, "toolbar should work after the sheet closes")

        // 2. The ink "KARTI PAYLAŞ" button on a proverb's own page.
        let proverbRow = app.staticTexts["kitabı kapamak"]
        scrollUntilHittable(proverbRow, in: app)
        proverbRow.tap()
        XCTAssertTrue(app.staticTexts["herhangi bir konu ile ilgiyi kesmek"].waitForExistence(timeout: 5))
        let proverbShare = app.buttons["KARTI PAYLAŞ"]
        scrollUntilHittable(proverbShare, in: app)
        proverbShare.tap()
        assertShareSheetOpensAndCloses(in: app, from: "proverb foot")

        // 3. Back on the entry, the card and text buttons at its foot.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let entryShare = app.buttons["KARTI PAYLAŞ"]
        scrollUntilHittable(entryShare, in: app)
        entryShare.tap()
        assertShareSheetOpensAndCloses(in: app, from: "entry foot")

        let textShare = app.buttons["METNİ PAYLAŞ"]
        scrollUntilHittable(textShare, in: app)
        textShare.tap()
        assertShareSheetOpensAndCloses(in: app, from: "entry text")
    }

    /// The share sheet's "Kopyala" (Copy) action shows for shared text and images; the
    /// sheet's close button dismisses it.
    @MainActor
    private func assertShareSheetOpensAndCloses(
        in app: XCUIApplication, from source: String,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let copy = app.buttons["Kopyala"].firstMatch
        let copyCell = app.cells["Kopyala"].firstMatch
        XCTAssertTrue(
            copy.waitForExistence(timeout: 8) || copyCell.exists,
            "share sheet from the \(source) should offer \"Kopyala\"", file: file, line: line
        )
        let close = app.buttons["Kapat"].firstMatch
        if close.waitForExistence(timeout: 2) {
            close.tap()
        } else {
            // No close button: drag the sheet down by its top edge.
            let top = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            top.press(forDuration: 0.05, thenDragTo: app.windows.firstMatch
                .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        }
        XCTAssertTrue(
            copy.waitForNonExistence(timeout: 5),
            "share sheet from the \(source) should close", file: file, line: line
        )
    }

    @MainActor
    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication) {
        var attempts = 0
        while !(element.exists && element.isHittable) && attempts < 12 {
            app.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element) should scroll into view")
    }
}
