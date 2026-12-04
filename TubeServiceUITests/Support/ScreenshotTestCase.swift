import XCTest

/// The base for fastlane snapshot tests. Screenshots are numbered in the order they're captured, so they appear in
/// that order in App Store Connect.
class ScreenshotTestCase: UITestCase {

    private var captureCount = 0

    @MainActor
    override func prepareForLaunch(_ app: XCUIApplication) {
        setupSnapshot(app)
    }

    /// Captures `page` as "NN-`name`" once it has finished loading.
    @MainActor
    func capture(
        _ page: some Page,
        as name: String,
        showsMap: Bool = false,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        page.rootElement.waitToExist(file: file, line: line)
        page.app.waitForLoadingToFinish(file: file, line: line)
        if showsMap {
            // MapKit doesn't tell UI tests when its tiles have loaded, and on a cold cache they can take seconds.
            Thread.sleep(forTimeInterval: 5)
        }
        captureCount += 1
        snapshot(String(format: "%02d-%@", captureCount, name))
    }
}
