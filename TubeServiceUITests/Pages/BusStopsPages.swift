import Shared
import XCTest

struct BusStopsPage: Page {
    let app: XCUIApplication
    var rootElement: XCUIElement { app.collectionViews[AccessibilityID.BusStops.list] }

    /// Taps a stop in the Nearby section, which opens its Stop screen.
    ///
    /// - Parameter stopID: A `BusStop` ID, e.g. "490000129R".
    func tapNearbyStop(_ stopID: String) -> BusStopArrivalsPage {
        app.buttons[AccessibilityID.BusPlace.stop(stopID)].tapWhenHittable()
        return .waitingToAppear(in: app)
    }

    /// A stop's row in the Favourites section.
    ///
    /// - Parameter stopID: A `BusStop` ID, e.g. "490000129R".
    func favouriteStop(_ stopID: String) -> XCUIElement {
        app.buttons[AccessibilityID.BusStops.favouriteStop(stopID)]
    }

    /// Taps a stop in the Favourites section, which opens its Stop screen.
    ///
    /// - Parameter stopID: A `BusStop` ID, e.g. "490000129R".
    func tapFavouriteStop(_ stopID: String) -> BusStopArrivalsPage {
        favouriteStop(stopID).tapWhenHittable()
        return .waitingToAppear(in: app)
    }

    /// Taps the search field, which shows the Recent list while there's no search text.
    func tapSearchField() -> RecentBusStopsPage {
        app.searchField.tapWhenHittable()
        return .waitingToAppear(in: app)
    }

    /// Types into the search field, which replaces the list with the stops or places that match.
    func typeInSearchField(_ text: String) -> BusStopSearchResultsPage {
        app.searchField.tapWhenHittable()
        app.searchField.typeText(text)
        return .waitingToAppear(in: app)
    }
}

struct RecentBusStopsPage: Page {
    let app: XCUIApplication
    var rootElement: XCUIElement { app.collectionViews[AccessibilityID.RecentStops.list] }

    /// A stop's row in the Recent list.
    ///
    /// - Parameter stopID: A `BusStop` ID, e.g. "490000129R".
    func recentStop(_ stopID: String) -> XCUIElement {
        app.buttons[AccessibilityID.BusStops.recentStop(stopID)]
    }
}

struct BusStopSearchResultsPage: Page {
    let app: XCUIApplication
    var rootElement: XCUIElement { app.collectionViews[AccessibilityID.BusStopSearchResults.list] }

    /// Taps a stop in the results, which opens its Stop screen.
    ///
    /// - Parameter stopID: A `BusStop` ID, e.g. "490000129R".
    func tapStop(_ stopID: String) -> BusStopArrivalsPage {
        app.buttons[AccessibilityID.BusPlace.stop(stopID)].tapWhenHittable()
        return .waitingToAppear(in: app)
    }
}
