import Foundation

/// The accessibility identifiers UI tests find elements by. The app and PresentationViews set them and the UI tests
/// query them, so both sides share one spelling.
///
/// Identifiers that vary per row take the model's raw ID as a `String`, so the UI test target never needs model types.
public enum AccessibilityID {

    /// On iPhone, the tab bar's buttons only get these once the selected tab first changes (seen on iOS 27), so UI
    /// tests find iPhone tabs by position. The iPad sidebar has them from launch.
    public enum Tab {
        public static let lineStatus = "tab.lineStatus"
        public static let journeyPlanner = "tab.journeyPlanner"
        public static let trains = "tab.trains"
        public static let buses = "tab.buses"
        public static let maps = "tab.maps"
    }

    public enum NavigationButton {
        /// The close button of a presented screen.
        public static let close = "navigationButton.close"
    }

    /// The Station or Stop screen's info button.
    public enum StopInfoButton {
        public static let button = "stopInfoButton"
    }

    public enum FavouritesButton {
        /// The add/remove favourite button, by `FavouritesButton.Style` raw value (`small` or `large`).
        public static func button(_ style: String) -> String { "favouritesButton.\(style)" }
    }

    public enum LineStatus {
        public static let list = "lineStatus.list"
        public static let filterToday = "lineStatus.filter.today"
        public static let filterTomorrow = "lineStatus.filter.tomorrow"
        public static let filterThisWeekend = "lineStatus.filter.thisWeekend"
        public static let filterFuture = "lineStatus.filter.future"
        public static let editFavouritesButton = "lineStatus.editFavouritesButton"

        /// A line's row outside the Favourites section, by `TrainLineID` raw value.
        public static func line(_ lineID: String) -> String { "lineStatus.line.\(lineID)" }
        /// A line's row in the Favourites section, by `TrainLineID` raw value.
        public static func favouriteLine(_ lineID: String) -> String { "lineStatus.favourite.\(lineID)" }
    }

    public enum LineStatusDetail {
        public static let content = "lineStatusDetail.content"
    }

    public enum JourneyPlanner {
        public static let form = "journeyPlanner.form"
        public static let fromField = "journeyPlanner.fromField"
        public static let toField = "journeyPlanner.toField"
        public static let planMyJourneyButton = "journeyPlanner.planMyJourneyButton"
        /// Every recent journey row shares this; query with `firstMatch` or by index.
        public static let recentJourney = "journeyPlanner.recentJourney"
    }
    public enum JourneyLocationPicker {
        public static let list = "journeyLocationPicker.list"
        public static let searchField = "journeyLocationPicker.searchField"
        /// Every search result row shares this; query with `firstMatch` or by index. Suggestions don't have it, so a
        /// test can wait for the results to replace them.
        public static let searchResult = "journeyLocationPicker.searchResult"
    }

    public enum JourneyResults {
        public static let content = "journeyResults.content"
        /// A journey's card, which expands when tapped. Every journey shares this; query with `firstMatch` or by index.
        public static let journey = "journeyResults.journey"
        /// The button that shows a leg's stops. Every leg with stops shares this.
        public static let stopsToggle = "journeyResults.stopsToggle"
    }

    public enum Stations {
        public static let list = "stations.list"

        /// A station row in the Recent section that opens its Station screen, by `Station` ID.
        public static func station(_ stationID: String) -> String { "stations.station.\(stationID)" }
        /// A station row in the Favourites section that opens its Station screen, by `Station` ID.
        public static func favouriteStation(_ stationID: String) -> String {
            "stations.favourite.station.\(stationID)"
        }
    }

    public enum RecentStops {
        /// The Recent list that replaces a tab's landing list while search is active with no text.
        public static let list = "recentStops.list"
    }

    public enum BusStops {
        public static let list = "busStops.list"

        /// A bus stop row in the Recent list, by `BusStop` ID.
        public static func recentStop(_ stopID: String) -> String { "busStops.recent.stop.\(stopID)" }
        /// A bus stop row in the Favourites section, by `BusStop` ID.
        public static func favouriteStop(_ stopID: String) -> String { "busStops.favourite.stop.\(stopID)" }
    }

    public enum BusPlace {
        /// A stop's row inside a place, by `BusStop` ID. Places appear in Nearby, route search results and the stops
        /// near a searched place.
        public static func stop(_ stopID: String) -> String { "busPlace.stop.\(stopID)" }
    }

    public enum BusStopSearchResults {
        public static let list = "busStopSearchResults.list"
    }

    public enum ArrivalsBoard {
        /// Each platform board's name. Every board shares this; query with `firstMatch` or by index.
        public static let platformName = "arrivalsBoard.platformName"
    }

    public enum Nearby {
        /// A nearby station row, by `Station` ID.
        public static func station(_ stationID: String) -> String { "nearby.station.\(stationID)" }
    }

    public enum StationArrivals {
        public static let content = "stationArrivals.content"

        /// The chip that shows a line group's boards, by `Station.LineGroup` ID.
        public static func lineChip(_ lineGroupID: String) -> String { "stationArrivals.lineChip.\(lineGroupID)" }
    }

    public enum StationInfo {
        public static let list = "stationInfo.list"

        /// A line's row, by `TrainLineID` raw value.
        public static func line(_ lineID: String) -> String { "stationInfo.line.\(lineID)" }
    }

    public enum BusStopArrivals {
        public static let content = "busStopArrivals.content"

        /// The chip that shows only one route's arrivals, by route name, e.g. "73".
        public static func routeChip(_ route: String) -> String { "busStopArrivals.routeChip.\(route)" }
    }

    public enum BusStopInfo {
        public static let list = "busStopInfo.list"
    }

    public enum Maps {
        public static let list = "maps.list"
    }
}
