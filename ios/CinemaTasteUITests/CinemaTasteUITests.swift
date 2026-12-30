import XCTest

/// Walks every screen of the app in the simulator and uses each feature that needs no key (TMDb and Jellyfin need
/// the user's own keys), in both languages and both looks. Each step is kept as a screenshot in the result bundle
/// (.github/workflows/simulator-test.yml exports them). The tests run in name order and share the app's data.
final class CinemaTasteUITests: XCTestCase {
    let app = XCUIApplication()

    /// A journal made of the app's own list, for the pages that need one.
    private let sample = "pick-spirited-away:WATCHED:5," +
        "pick-the-lives-of-others:WATCHED:5," +
        "pick-chernobyl:WATCHED:5," +
        "pick-12-angry-men:WATCHED:4," +
        "pick-sherlock:WATCHED:4," +
        "pick-the-office:WATCHED:3," +
        "pick-get-out:WATCHED:2," +
        "pick-alien:WATCHED:2," +
        "pick-arrival:QUEUE:0," +
        "pick-the-pianist:QUEUE:0," +
        "pick-dark:QUEUE:0," +
        "pick-coco:QUEUE:0," +
        "pick-theeb:WATCHLIST:0," +
        "pick-memento:WATCHLIST:0," +
        "pick-mad-max-fury-road:ARCHIVE:0"

    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ lang: String, dark: Bool = false, filled: Bool = false) {
        app.launchArguments = ["-AppleLanguages", "(\(lang))", "-AppleLocale", lang == "ar" ? "ar_SA" : "en_US"]
        app.launchEnvironment = filled ? ["TASTE_SAMPLE": sample] : [:]
        if dark { app.launchEnvironment["TASTE_DARK"] = "1" }
        app.launch()
    }

    private func shot(_ name: String) {
        sleep(1)
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func tab(_ label: String) {
        let b = app.tabBars.buttons[label]
        XCTAssertTrue(b.waitForExistence(timeout: 15), "tab \(label)")
        b.tap()
    }

    private func press(_ label: String) {
        let b = app.buttons[label].firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 10), "button \(label)")
        b.tap()
    }

    private func type(_ field: String, _ text: String) {
        let f = app.textFields[field]
        XCTAssertTrue(f.waitForExistence(timeout: 5), "field \(field)")
        f.tap()
        f.typeText(text)
    }

    private func see(_ text: String) {
        let found = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        XCTAssertTrue(found.waitForExistence(timeout: 10), "the page shows \(text)")
    }

    /// A row is one button whose label starts with the title's name.
    private func row(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func open(_ name: String) {
        XCTAssertTrue(row(name).waitForExistence(timeout: 10), "\(name) is listed")
        row(name).tap()
    }

    private func back() {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        sleep(1)
    }

    func test1_English() {
        launch("en")
        see("Start with what you've seen")
        shot("en-01-tonight-empty")
        tab("My lists"); shot("en-02-lists-empty")

        // Discover works with no key: the app's own list, by kind and by genre, and a search in it
        tab("Discover")
        XCTAssertTrue(row("The Shawshank Redemption").waitForExistence(timeout: 10))
        shot("en-03-discover")
        press("Series")
        XCTAssertFalse(row("The Shawshank Redemption").exists, "only series are left")
        press("All")
        type("Search films and series", "Arriv")
        XCTAssertTrue(row("Arrival").waitForExistence(timeout: 5), "found in the app's list")
        shot("en-04-discover-search")
        open("Arrival")
        see("Rate a title that shares a genre")
        shot("en-05-title-new")
        press("I want to watch it")
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5))
        shot("en-06-added")
        press("Undo")
        XCTAssertTrue(app.buttons["Consider it"].waitForExistence(timeout: 5), "undo takes it out again")
        press("I want to watch it")

        // Rate it: Save stays off until stars are chosen, and Cancel leaves the title where it was
        press("I watched it")
        XCTAssertTrue(app.navigationBars.buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars.buttons["Save"].isEnabled, "Save needs a rating")
        app.navigationBars.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Not sure yet"].waitForExistence(timeout: 5), "still on the to-watch list")
        press("I watched it")
        app.descendants(matching: .any)["star-5"].firstMatch.tap()
        shot("en-07-rate")
        app.navigationBars.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Change my rating"].waitForExistence(timeout: 5))
        back()

        // The number appears on another title of the same genre, with its reason
        press("Clear")
        open("Interstellar")
        see("Sci-Fi: you give it 5.0 of 5 on average, from 1 title")
        shot("en-08-title-reasons")
        press("Consider it")
        back()

        // By hand
        tab("My lists")
        app.navigationBars.buttons["Add a title"].tap()
        type("Title", "The Room"); type("Year", "2003")
        app.buttons["Drama"].firstMatch.tap()
        shot("en-09-add-by-hand")
        app.navigationBars.buttons["Save"].tap()
        XCTAssertTrue(row("The Room").waitForExistence(timeout: 5))
        press("Considering 1")
        XCTAssertTrue(row("Interstellar").waitForExistence(timeout: 5))
        tab("Watched")
        XCTAssertTrue(row("Arrival").waitForExistence(timeout: 5))

        tab("More"); XCTAssertTrue(row("Support").exists, "the support row"); shot("en-10-more")
        row("TMDb and my library").tap(); see("A free API key"); shot("en-11-settings"); back()
        row("About and data").tap(); see("Copyright (c) 2026 IbnKabed"); shot("en-12-about")
        app.buttons["Export journal"].tap()
        sleep(3)
        shot("en-13-export-sheet")
    }

    /// Every page with a filled journal.
    private func walk(_ lang: String, dark: Bool) {
        let ar = lang == "ar", name = "\(lang)-\(dark ? "dark" : "light")"
        launch(lang, dark: dark, filled: true)
        see(ar ? "الأول في قائمتك" : "First on your list"); shot("\(name)-1-tonight")
        app.swipeUp(); shot("\(name)-2-tonight-more")
        tab(ar ? "قوائمي" : "My lists"); shot("\(name)-3-lists")
        open(ar ? "عازف البيانو" : "The Pianist"); see(ar ? "كم يناسبك" : "How it fits you"); shot("\(name)-4-title"); back()
        tab(ar ? "اكتشف" : "Discover"); shot("\(name)-5-discover")
        tab(ar ? "شاهدته" : "Watched"); shot("\(name)-6-watched")
        open(ar ? "المخطوفة" : "Spirited Away"); shot("\(name)-7-watched-title"); back()
        tab(ar ? "المزيد" : "More")
        row(ar ? "ذائقتي" : "My taste").tap(); see(ar ? "ما يهمّك" : "What matters to you"); shot("\(name)-8-taste"); back()
    }

    func test2_ArabicDark() { walk("ar", dark: true) }

    func test2_ArabicLight() {
        walk("ar", dark: false)
        row("TMDb ومكتبتي").tap(); shot("ar-light-9-settings"); back()
        row("عن التطبيق والبيانات").tap(); shot("ar-light-10-about")
        tab("شاهدته"); app.navigationBars.buttons["شاهدت…"].tap(); shot("ar-light-11-rate")
    }

    func test2_EnglishDark() { walk("en", dark: true) }
    func test2_EnglishLight() { walk("en", dark: false) }

    func test3_DeleteAll() {
        launch("en", filled: true)
        tab("More")
        row("About and data").tap()
        press("Delete all titles")
        shot("en-14-delete-confirm")
        app.buttons.matching(identifier: "Delete").firstMatch.tap()
        tab("Watched")
        see("Rate what you have watched")
        XCTAssertFalse(row("Spirited Away").exists, "everything deleted")
        shot("en-15-after-delete")
    }
}
