import Shared
import XCTest

struct StationsPage: Page {
    let app: XCUIApplication
    var rootElement: XCUIElement { app.collectionViews[AccessibilityID.Stations.list] }

    /// Taps a station in the Nearby section, which opens its Station screen.
    ///
    /// - Parameter stationID: A `Station` ID, e.g. "HUBKGX".
    func tapNearbyStation(_ stationID: String) -> StationArrivalsPage {
        app.buttons[AccessibilityID.Nearby.station(stationID)].tapWhenHittable()
        return .waitingToAppear(in: app)
    }

    /// A station's row in the Favourites section.
    ///
    /// - Parameter stationID: A `Station` ID, e.g. "HUBKGX".
    func favouriteStation(_ stationID: String) -> XCUIElement {
        app.buttons[AccessibilityID.Stations.favouriteStation(stationID)]
    }

    /// Taps a favourite station, which opens its Station screen.
    func tapFavouriteStation(_ stationID: String) -> StationArrivalsPage {
        favouriteStation(stationID).tapWhenHittable()
        return .waitingToAppear(in: app)
    }
    /// Taps the search field, which shows the Recent list while there's no search text.
    func tapSearchField() -> RecentStationsPage {
        app.searchField.tapWhenHittable()
        return .waitingToAppear(in: app)
    }
}

struct RecentStationsPage: Page {
    let app: XCUIApplication
    var rootElement: XCUIElement { app.collectionViews[AccessibilityID.RecentStops.list] }

    /// A station's row in the Recent list.
    ///
    /// - Parameter stationID: A `Station` ID, e.g. "HUBKGX".
    func recentStation(_ stationID: String) -> XCUIElement {
        app.buttons[AccessibilityID.Stations.station(stationID)]
    }
}
