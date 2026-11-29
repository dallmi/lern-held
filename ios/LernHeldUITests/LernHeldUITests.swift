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

        let tile = web.buttons.matching(NSPredicate(format: "label CONTAINS 'Zähl-Held'")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 10), "Kachel „Zähl-Held“ nicht gefunden")
        waitUntilHittable(tile)
        sleep(2)                                   // Ein-Blend-Animation abwarten
        attachScreenshot(named: "1-Menü")

        tile.tap()

        // Im Spiel: Frage „Wie viele …?“ und der Home-Knopf erscheinen
        let question = web.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Wie viele'")).firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 15), "Spiel „Zähl-Held“ wurde nicht gestartet")
        sleep(2)
        attachScreenshot(named: "2-Zähl-Held")

        // Zurück ins Menü (die Web-App hat mehrere „Zurück zum Menü“-Knöpfe; der sichtbare zählt)
        let homeButtons = web.buttons.matching(NSPredicate(format: "label == 'Zurück zum Menü'"))
        let home = homeButtons.allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(home, "Home-Knopf fehlt im Spiel")
        home?.tap()
        waitUntilHittable(tile)
        attachScreenshot(named: "3-zurück-im-Menü")
    }

    private func waitUntilHittable(_ element: XCUIElement, timeout: TimeInterval = 20) {
        let hittable = expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: element)
        wait(for: [hittable], timeout: timeout)
    }

    private func attachScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
