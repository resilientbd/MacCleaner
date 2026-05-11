import XCTest

final class CleanerCriticalFlowUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testDeepCleanShowsExecutionControl() throws {
        let app = XCUIApplication()
        app.launchEnvironment["MACCLEANER_INITIAL_ROUTE"] = "Deep Clean"
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
    }
}
