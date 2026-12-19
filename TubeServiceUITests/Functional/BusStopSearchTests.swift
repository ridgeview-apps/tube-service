import Shared
import XCTest

final class BusStopSearchTests: UITestCase {

    private var configuration: TubeUITestLaunchConfiguration {
        TubeUITestLaunchConfiguration(
            now: UITestScenario.Fixtures.functional.now,
            timeZoneIdentifier: "Europe/London",
            disablesAnimations: true,
            scenario: UITestScenario(fixtures: .functional, savedState: .freshInstall)
        )
    }

    private let kingsCrossStopRID = "490000129R"

    @MainActor
    func testRouteSearchOpensAStopOnTheRoute() throws {
        let app = try launchApp(with: configuration)
        let stop =
            LineStatusPage.waitingToAppear(in: app)
            .tabBar.tapBusesTab()
            .typeInSearchField("73")
            .tapStop(kingsCrossStopRID)

        stop.routeChip("73").waitToExist()
    }

    @MainActor
    func testOpenedStopAppearsInRecent() throws {
        let app = try launchApp(with: configuration)
        let recents =
            LineStatusPage.waitingToAppear(in: app)
            .tabBar.tapBusesTab()
            .tapNearbyStop(kingsCrossStopRID)
            .tapBackButton()
            .tapSearchField()

        recents.recentStop(kingsCrossStopRID).waitToExist()
    }
}
