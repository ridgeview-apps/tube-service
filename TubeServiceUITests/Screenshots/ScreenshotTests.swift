import Shared
import XCTest

/// The App Store screenshots, captured by `fastlane snapshot`. Only released features appear; features still behind
/// debug flags are covered by the functional tests instead.
final class ScreenshotTests: ScreenshotTestCase {

    private var configuration: TubeUITestLaunchConfiguration {
        TubeUITestLaunchConfiguration(
            now: UITestScenario.Fixtures.screenshots.now,
            timeZoneIdentifier: "Europe/London",
            disablesAnimations: true,
            scenario: UITestScenario(fixtures: .screenshots, savedState: .returningUser)
        )
    }

    @MainActor
    func testAppStoreScreenshots() throws {
        let app = try launchApp(with: configuration)

        let lineStatus = LineStatusPage.waitingToAppear(in: app)
        capture(lineStatus, as: "ServiceStatuses-Today")

        let lineDetail = lineStatus.tapFavouriteLine("elizabeth")
        capture(lineDetail, as: "ServiceStatusDetail-Today")

        let weekend = lineDetail.tapBackButton().tapThisWeekendFilter()
        capture(weekend, as: "ServiceStatuses-Weekend")

        let journeyResults =
            weekend.tabBar
            .tapJourneyPlannerTab()
            .tapFirstRecentJourney()
            .tapFirstJourney()
            .tapFirstStopsButton()
        capture(journeyResults, as: "JourneyPlannerResults")

        let arrivals = journeyResults.tabBar.tapTrainsTab()
        capture(arrivals, as: "Arrivals", showsMap: true)

        let abbeyWood = arrivals.tapFavouriteStation("HUBABW")
        capture(abbeyWood, as: "Station-AbbeyWood")

        let kingsCross =
            abbeyWood
            .tapBackButton()
            .tapFavouriteStation("HUBKGX")
            .tapLineChip("940GZZLUKSX-northern")
        capture(kingsCross, as: "Station-KingsCross")

        let busStop = kingsCross.tabBar.tapBusesTab().tapFavouriteStop("490000129R")
        capture(busStop, as: "BusStop-KingsCross")

        let buses = busStop.tapBackButton()
        capture(buses, as: "Buses", showsMap: true)

        let maps = buses.tabBar.tapMapsTab()
        capture(maps, as: "Maps")
    }
}
