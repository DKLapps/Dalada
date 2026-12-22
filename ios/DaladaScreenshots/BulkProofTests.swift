import XCTest

/// ВРЕМЕННО: снимки кнопок выбора в экипировке.
final class BulkProofTests: XCTestCase {
    @MainActor
    func testSelectionButtons() throws {
        let environment = ProcessInfo.processInfo.environment
        let language = environment["SCREENSHOT_LANGUAGE"] ?? "ru"
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(\(language))", "-AppleLocale", "\(language)_KZ"]
        app.launchEnvironment["DALADA_BULK_PROOF"] = "1"
        app.launch()
        let bar = app.navigationBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 60))
        sleep(4)
        dump(app, "browsing-\(language)")
        let names = ["bulk.select", "Выбрать", "Таңдау", "Select"]
        let select = bar.buttons.matching(NSPredicate(format: "label IN %@", names)).firstMatch
        XCTAssertTrue(select.waitForExistence(timeout: 10))
        select.tap()
        sleep(2)
        dump(app, "selecting-\(language)")
        bar.buttons.element(boundBy: 0).tap()
        sleep(2)
        dump(app, "selected-\(language)")
    }

    @MainActor
    private func dump(_ app: XCUIApplication, _ name: String) {
        print("PROOF \(name): bar=\(app.navigationBars.buttons.allElementsBoundByIndex.map(\.label)) all=\(app.buttons.allElementsBoundByIndex.map(\.label))")
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
