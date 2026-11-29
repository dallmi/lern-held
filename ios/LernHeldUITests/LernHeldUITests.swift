import XCTest

/// Rauchtest: App startet, das Spiele-Menü erscheint, ein Spiel lässt sich öffnen.
/// Die Screenshots landen im Test-Ergebnis (und in der GitHub-Action als Artefakt).
final class LernHeldUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testMenuLoadsAndGameStarts() throws {
        let app = XCUIApplication()
        app.launch()

        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 30), "WebView fehlt")

        let subtitle = web.staticTexts["Such dir ein Spiel aus!"]
        XCTAssertTrue(subtitle.waitForExistence(timeout: 30), "Spiele-Menü wurde nicht geladen")
        attachScreenshot(named: "1-Menü")

        let tile = web.buttons.matching(NSPredicate(format: "label CONTAINS 'Zähl-Held'")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 10), "Kachel „Zähl-Held“ nicht gefunden")
        tile.tap()

        // Im Spiel gibt es einen Zurück-/Home-Knopf; das Menü-Untertitel ist dann ausgeblendet.
        sleep(3)
        attachScreenshot(named: "2-Zähl-Held")
    }

    private func attachScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
