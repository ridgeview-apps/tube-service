import Shared
import XCTest

final class BusStopInfoTests: UITestCase {

    private var configuration: TubeUITestLaunchConfiguration {
        TubeUITestLaunchConfiguration(
            now: UITestScenario.Fixtures.functional.now,
            timeZoneIdentifier: "Europe/London",
            disablesAnimations: true,
            scenario: UITestScenario(fixtures: .functional, seed: .freshInstall, enablesUnreleasedFeatures: true)
        )
    }

    private let kingsCrossStopRID = "490000129R"

    @MainActor
    func testInfoSheetClosesBackToTheStop() throws {
        let app = try launchApp(with: configuration)
        let stop =
            LineStatusPage.waitingToAppear(in: app)
            .tabBar.tapBusesTab()
            .tapNearbyStop(kingsCrossStopRID)

        let returnedStop =
            stop
            .tapInfoButton()
            .tapCloseButton()

        app.collectionViews[AccessibilityID.BusStopInfo.list].waitToDisappear()
        returnedStop.routeChip("73").waitToExist()
    }
}
