import Shared
import XCTest

final class StationRecentsTests: UITestCase {

    private var configuration: TubeUITestLaunchConfiguration {
        TubeUITestLaunchConfiguration(
            now: UITestScenario.Fixtures.functional.now,
            timeZoneIdentifier: "Europe/London",
            disablesAnimations: true,
            scenario: UITestScenario(fixtures: .functional, savedState: .freshInstall)
        )
    }

    private let kingsCrossStationID = "HUBKGX"

    @MainActor
    func testOpenedStationAppearsInRecent() throws {
        let app = try launchApp(with: configuration)
        let recents =
            LineStatusPage.waitingToAppear(in: app)
            .tabBar.tapTrainsTab()
            .tapNearbyStation(kingsCrossStationID)
            .tapBackButton()
            .tapSearchField()

        recents.recentStation(kingsCrossStationID).waitToExist()
    }
}
