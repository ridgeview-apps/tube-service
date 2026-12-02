import Shared
import XCTest

struct BusStopArrivalsPage: Page {
    let app: XCUIApplication
    var rootElement: XCUIElement { app.scrollViews[AccessibilityID.BusStopArrivals.content] }

    /// A route's chip, shown only at stops with more than one route.
    ///
    /// - Parameter route: A route name, e.g. "73".
    func routeChip(_ route: String) -> XCUIElement {
        app.buttons[AccessibilityID.BusStopArrivals.routeChip(route)]
    }

    /// Taps a route's chip, which shows only that route's arrivals.
    func tapRouteChip(_ route: String) -> BusStopArrivalsPage {
        routeChip(route).tapWhenHittable()
        return self
    }

    /// Taps the star in the navigation bar, which adds the stop to the favourites (or asks to remove it).
    func tapFavouriteButton() -> BusStopArrivalsPage {
        app.buttons[AccessibilityID.FavouritesButton.button("small")].tapWhenHittable()
        return self
    }

    /// Taps the info button in the navigation bar, which presents the stop's routes, notices and location.
    func tapInfoButton() -> BusStopInfoPage {
        app.buttons[AccessibilityID.StopInfoButton.button].tapWhenHittable()
        return .waitingToAppear(in: app)
    }

    /// Taps the back button, which returns to the Buses screen the Stop screen was opened from.
    func tapBackButton() -> BusStopsPage {
        app.tapBackButton()
        return .waitingToAppear(in: app)
    }
}

struct BusStopInfoPage: Page {
    let app: XCUIApplication
    var rootElement: XCUIElement { app.collectionViews[AccessibilityID.BusStopInfo.list] }

    /// Taps the close button, which returns to the Stop screen underneath.
    func tapCloseButton() -> BusStopArrivalsPage {
        app.buttons[AccessibilityID.NavigationButton.close].tapWhenHittable()
        return .waitingToAppear(in: app)
    }
}
