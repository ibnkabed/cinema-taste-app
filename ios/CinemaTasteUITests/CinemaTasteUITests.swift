import XCTest

/// Walks every screen of the app in the simulator and uses each feature that needs no key (TMDb and Jellyfin need
/// the user's own keys): adding to the watchlist, rating a watched title, editing, the taste page, settings, export,
/// and deleting everything. Each step is kept as a screenshot in the result bundle
/// (.github/workflows/simulator-test.yml exports them). The tests run in name order and share the app's data.
final class CinemaTasteUITests: XCTestCase {
    let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ lang: String) {
        app.launchArguments = ["-AppleLanguages", "(\(lang))", "-AppleLocale", lang == "ar" ? "ar_SA" : "en_US"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func tab(_ label: String) {
        let b = app.tabBars.buttons[label]
        XCTAssertTrue(b.waitForExistence(timeout: 10), "tab \(label)")
        b.tap()
    }

    private func type(_ field: String, _ text: String) {
        let f = app.textFields[field]
        XCTAssertTrue(f.waitForExistence(timeout: 5), "field \(field)")
        f.tap()
        f.typeText(text)
    }

    /// A row's text starts with the title's name (rows add the year, like "Inception (2010)").
    private func row(_ name: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func back() {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    func test1_English() {
        launch("en")
        XCTAssertTrue(app.navigationBars["Tonight"].waitForExistence(timeout: 15))
        shot("en-01-home-empty")

        // Watchlist: add a candidate by hand
        tab("My lists")
        shot("en-02-lists-empty")
        app.navigationBars.buttons["Add to watchlist"].tap()
        type("Title", "Inception")
        type("Year", "2010")
        app.buttons["Sci-Fi"].firstMatch.tap()
        shot("en-03-add-watchlist")
        app.navigationBars.buttons["Save"].tap()
        app.buttons["Watchlist (1)"].tap()
        XCTAssertTrue(row("Inception").waitForExistence(timeout: 5), "the saved title is listed")
        shot("en-04-lists-one")
        row("Inception").tap()
        shot("en-05-title-detail")
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Add to watchlist"].waitForExistence(timeout: 5))
        app.navigationBars.buttons["Cancel"].tap()
        back()

        // Watched: rate two titles; Save stays off until a rating is chosen
        tab("Watched")
        shot("en-06-watched-empty")
        for (name, stars, genre) in [("Spirited Away", 5, "Animation"), ("The Room", 1, "Drama")] {
            app.navigationBars.buttons["I watched…"].tap()
            type("Title", name)
            XCTAssertFalse(app.navigationBars.buttons["Save"].isEnabled, "Save needs a rating")
            app.descendants(matching: .any)["star-\(stars)"].firstMatch.tap()
            app.buttons[genre].firstMatch.tap()
            if name == "Spirited Away" { shot("en-07-rate-title") }
            XCTAssertTrue(app.navigationBars.buttons["Save"].isEnabled)
            app.navigationBars.buttons["Save"].tap()
            XCTAssertTrue(row(name).waitForExistence(timeout: 5), "\(name) is listed")
        }
        shot("en-08-watched-two")
        row("Spirited Away").tap()
        shot("en-09-watched-detail")
        back()

        // Home now counts and ranks them
        tab("Home")
        shot("en-10-home-filled")

        // Discover without a key explains where to add it
        tab("Discover")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'TMDb API key'")).firstMatch.waitForExistence(timeout: 5))
        shot("en-11-discover-no-key")

        // More: taste, settings, about and export
        tab("More")
        shot("en-12-more")
        app.buttons["My taste"].tap()
        shot("en-13-taste")
        back()
        app.buttons["Settings: TMDb and Jellyfin library"].tap()
        shot("en-14-settings")
        back()
        app.buttons["About and data"].tap()
        XCTAssertTrue(app.links["Source code on GitHub"].exists || app.buttons["Source code on GitHub"].exists, "source link")
        shot("en-15-about")
        app.buttons["Export journal"].tap()
        sleep(3)
        shot("en-16-export-sheet")
        let close = app.buttons["Close"]
        if close.waitForExistence(timeout: 5) { close.tap() } else { app.swipeDown(velocity: .fast) }
        sleep(1)
    }

    func test2_Arabic() {
        launch("ar")
        XCTAssertTrue(app.navigationBars["الليلة"].waitForExistence(timeout: 15))
        shot("ar-01-home")
        tab("قوائمي"); shot("ar-02-lists")
        tab("اكتشف"); shot("ar-03-discover")
        tab("شاهدته"); shot("ar-04-watched")
        XCTAssertTrue(row("Spirited Away").exists, "data kept between launches")
        app.navigationBars.buttons["شاهدت…"].tap(); shot("ar-05-rate-form")
        app.navigationBars.buttons["إلغاء"].tap()
        tab("المزيد"); shot("ar-06-more")
        app.buttons["ذائقتي"].tap(); shot("ar-07-taste"); back()
        app.buttons["الإعدادات: TMDb ومكتبة Jellyfin"].tap(); shot("ar-08-settings"); back()
        app.buttons["عن التطبيق والبيانات"].tap(); shot("ar-09-about")
    }

    func test3_DeleteAll() {
        launch("en")
        tab("More")
        app.buttons["About and data"].tap()
        app.buttons["Delete all titles"].tap()
        shot("en-17-delete-confirm")
        app.buttons.matching(identifier: "Delete").firstMatch.tap()
        tab("Watched")
        XCTAssertFalse(row("Spirited Away").exists, "everything deleted")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Rate what you have watched'")).firstMatch.exists)
        shot("en-18-after-delete")
    }
}
