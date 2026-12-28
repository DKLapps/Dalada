import CoreLocation
import XCTest

/// ВРЕМЕННО: приложение открывает новую карту (сервер map/tmp/serve.py) — страна и точки из MAP_SPOTS.
final class ScreenshotTests: XCTestCase {
    @MainActor
    func testAppStoreScreens() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(ru)", "-AppleLocale", "ru_KZ", "-intro.completed", "YES", "-map.tourSeen", "YES"]
        let spots = (ProcessInfo.processInfo.environment["MAP_SPOTS"] ?? "").split(separator: ";").map(String.init)
        for (index, spot) in spots.enumerated() {
            let parts = spot.split(separator: ",").compactMap { Double($0) }
            XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: parts[0], longitude: parts[1]))
            app.launch()
            XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 60), "Нет панели вкладок")
            app.tabBars.firstMatch.buttons.element(boundBy: 1).tap()
            allow()
            pause(15)
            if index == 0 { snap("app-start") }
            app.buttons["Где я"].firstMatch.tap()
            allow()
            pause(15)
            snap("app-spot\(index + 1)")
        }
        XCTAssertEqual(app.state, .runningForeground)
    }

    private func allow() {
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        guard alert.waitForExistence(timeout: 4) else { return }
        alert.buttons.element(boundBy: 1).tap()
    }
    private func pause(_ s: TimeInterval) { _ = XCTWaiter.wait(for: [XCTestExpectation(description: "pause")], timeout: s) }
    private func snap(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }
}
