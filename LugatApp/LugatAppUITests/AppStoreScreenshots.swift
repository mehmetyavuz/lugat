import XCTest

/// The App Store screenshots, taken on whatever device the test runs on (the
/// iPhone shows the stack, the iPad the two columns, an open iPhone Duo the
/// open book). Skipped in ordinary test
/// runs: `Tools/app-store-screenshots.sh` runs it with `LUGAT_SCREENSHOTS=1`
/// and exports the images, named by their order in the store.
final class AppStoreScreenshots: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["LUGAT_SCREENSHOTS"] == "1",
            "Only for Tools/app-store-screenshots.sh"
        )
        continueAfterFailure = false
    }

    @MainActor
    func testTakeScreenshots() throws {
        let app = XCUIApplication()
        // In-memory favorites and history: the shots show only what this
        // test looks up, whatever the simulator saved before.
        // Turkish system strings (share sheet, keyboard) whatever the
        // simulator's own language.
        app.launchArguments = ["-uitesting", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        XCTAssertTrue(searchField(in: app).waitForExistence(timeout: 15))

        // 2. An entry: meanings, examples with their authors, a favorite.
        search("gönül", in: app)
        tapWhenReady(app.staticTexts["gönül"].firstMatch)
        settle(app)
        tapWhenReady(app.buttons["Favorilere ekle"].firstMatch)
        snap("02-madde")

        // 3. An inflected word leads to its dictionary form.
        search("kitaplarımızdan", in: app)
        XCTAssertTrue(app.staticTexts["SÖZLÜK BİÇİMİ"].waitForExistence(timeout: 5))
        settle(app)
        snap("03-kok-bulma")
        tapWhenReady(app.buttons["kitap. “kitaplarımızdan” kelimesinin sözlük biçimi."])
        settle(app)
        tapWhenReady(app.buttons["Favorilere ekle"].firstMatch)

        // 4. A description finds the word.
        search("yağmurdan korunmak için kullanılan eşya", in: app)
        let umbrella = app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "şemsiye.")).firstMatch
        XCTAssertTrue(umbrella.waitForExistence(timeout: 5))
        settle(app)
        snap("04-anlamdan-kelime")
        umbrella.tap()
        settle(app)

        // 1. The home page, now with favorites and recent words under the
        //    word of the day. First in the store, taken last.
        returnToSearchPage(in: app)
        clearSearch(in: app)
        settle(app)
        snap("01-ana-sayfa")

        // 5. A proverb's own page, with its card and text share buttons.
        //    (The system share sheet itself would show the simulator's
        //    language, not Turkish.)
        search("gönül", in: app)
        tapWhenReady(app.staticTexts["gönül"].firstMatch)
        settle(app)
        let proverb = app.staticTexts["gönül vermek"]
        scrollUntilHittable(proverb, in: app)
        proverb.tap()
        XCTAssertTrue(app.buttons["KARTI PAYLAŞ"].waitForExistence(timeout: 5))
        settle(app)
        snap("05-atasozu")
    }

    // MARK: - Steps

    private func searchField(in app: XCUIApplication) -> XCUIElement {
        app.textFields["searchField"]
    }

    /// Types `text` into an empty search line, then puts the keyboard away.
    @MainActor
    private func search(_ text: String, in app: XCUIApplication) {
        returnToSearchPage(in: app)
        clearSearch(in: app)
        let field = searchField(in: app)
        tapWhenReady(field)
        field.typeText(text)
        hideKeyboard(in: app)
    }

    /// iPhone: pops entries until the search page shows. iPad: already there.
    /// The back button reads "Lügat", or just "Geri" where the bar is narrow
    /// (a closed iPhone Duo), so it's found by its identifier.
    @MainActor
    private func returnToSearchPage(in app: XCUIApplication) {
        for _ in 0..<5 where !searchField(in: app).isHittable {
            let back = app.buttons["BackButton"].firstMatch
            guard back.exists else { break }
            back.tap()
            sleep(1)
        }
    }

    /// "Vazgeç" clears the query and leaves the field.
    @MainActor
    private func clearSearch(in app: XCUIApplication) {
        let cancel = app.buttons["Vazgeç"]
        if cancel.exists, cancel.isHittable { cancel.tap() }
    }

    /// Return ends editing. On iPad the field keeps focus after opening a
    /// word, so this runs after every step.
    @MainActor
    private func hideKeyboard(in app: XCUIApplication) {
        if app.keyboards.firstMatch.exists { app.typeText("\n") }
    }

    @MainActor
    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication) {
        // Swipes the page that holds the element, not the app's middle: on
        // an open iPhone Duo that is the gutter between the pages.
        XCTAssertTrue(element.waitForExistence(timeout: 8), "\(element) should appear")
        let page = app.scrollViews
            .containing(NSPredicate(format: "label == %@", element.label)).firstMatch
        let target = page.exists ? page : app
        for _ in 0..<40 where !(element.exists && element.isHittable) {
            target.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "\(element) should scroll into view")
    }

    @MainActor
    private func tapWhenReady(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 8), "\(element) should appear")
        element.tap()
    }

    /// Lets pushes, fades and the keyboard finish before a shot.
    @MainActor
    private func settle(_ app: XCUIApplication) {
        hideKeyboard(in: app)
        sleep(2)
    }

    @MainActor
    private func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
