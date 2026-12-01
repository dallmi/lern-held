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

        // Erste Menü-Seite: die neuen Ziehen-Spiele
        let puzzle = web.buttons.matching(NSPredicate(format: "label CONTAINS 'Puzzle-Held'")).firstMatch
        XCTAssertTrue(puzzle.waitForExistence(timeout: 10), "Kachel „Puzzle-Held“ nicht gefunden")
        waitUntilHittable(puzzle)
        sleep(2)                                   // Ein-Blend-Animation abwarten
        attachScreenshot(named: "1-Menü")

        puzzle.tap()
        let ask = web.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Zieh die Teile'")).firstMatch
        XCTAssertTrue(ask.waitForExistence(timeout: 15), "Spiel „Puzzle-Held“ wurde nicht gestartet")
        sleep(2)
        attachScreenshot(named: "2-Puzzle-Held")
        goHome(web)
        waitUntilHittable(puzzle)

        // Back-Held: ein Stück Belag per Antippen auf den Kuchen legen
        let bake = web.buttons.matching(NSPredicate(format: "label CONTAINS 'Back-Held'")).firstMatch
        bake.tap()
        let bakeAsk = web.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Leg'")).firstMatch
        XCTAssertTrue(bakeAsk.waitForExistence(timeout: 15), "Spiel „Back-Held“ wurde nicht gestartet")
        sleep(2)
        attachScreenshot(named: "3-Back-Held")
        goHome(web)

        // Ein klassisches Spiel weiter hinten im Menü (über den Weiter-Pfeil blättern)
        let counting = web.buttons.matching(NSPredicate(format: "label CONTAINS 'Zähl-Held'")).firstMatch
        for _ in 0..<8 where !(counting.exists && counting.isHittable) {
            web.buttons["Nächste Seite"].tap()
            sleep(1)
        }
        waitUntilHittable(counting)
        counting.tap()
        let question = web.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Wie viele'")).firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 15), "Spiel „Zähl-Held“ wurde nicht gestartet")
        attachScreenshot(named: "4-Zähl-Held")
        goHome(web)
    }

    /// Die Web-App hat mehrere „Zurück zum Menü“-Knöpfe; der sichtbare zählt.
    private func goHome(_ web: XCUIElement) {
        let home = web.buttons.matching(NSPredicate(format: "label == 'Zurück zum Menü'"))
            .allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(home, "Home-Knopf fehlt im Spiel")
        home?.tap()
        sleep(1)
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
