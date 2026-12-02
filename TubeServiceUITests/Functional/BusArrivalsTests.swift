import Shared
import XCTest

final class BusArrivalsTests: UITestCase {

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
    func testFavouritedStopAppearsInFavourites() throws {
        let app = try launchApp(with: configuration)
        let buses = LineStatusPage.waitingToAppear(in: app).tabBar.tapBusesTab()
        XCTAssertFalse(buses.favouriteStop(kingsCrossStopRID).exists)

        let stop =
            buses
            .tapNearbyStop(kingsCrossStopRID)
            .tapRouteChip("73")
        XCTAssertTrue(stop.routeChip("73").isSelected)

        let returnedBuses =
            stop
            .tapFavouriteButton()
            .tapBackButton()
        returnedBuses.favouriteStop(kingsCrossStopRID).waitToExist()
    }
}
