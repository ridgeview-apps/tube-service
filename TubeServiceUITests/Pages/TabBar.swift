import Shared
import XCTest

/// The tab bar on iPhone, or the sidebar or top tab bar on iPad.
@MainActor
struct TabBar {

    /// The app's tabs, in the order it shows them. Buses only shows when a test turns on unreleased features.
    enum Tab: CaseIterable {
        case lineStatus, journeyPlanner, trains, buses, maps

        var identifier: String {
            switch self {
            case .lineStatus: AccessibilityID.Tab.lineStatus
            case .journeyPlanner: AccessibilityID.Tab.journeyPlanner
            case .trains: AccessibilityID.Tab.trains
            case .buses: AccessibilityID.Tab.buses
            case .maps: AccessibilityID.Tab.maps
            }
        }
    }

    let app: XCUIApplication

    func tapJourneyPlannerTab() -> JourneyPlannerPage {
        tap(.journeyPlanner)
        return .waitingToAppear(in: app)
    }

    func tapTrainsTab() -> StationsPage {
        tap(.trains)
        return .waitingToAppear(in: app)
    }

    func tapBusesTab() -> BusStopsPage {
        tap(.buses)
        return .waitingToAppear(in: app)
    }

    func tapMapsTab() -> MapsPage {
        tap(.maps)
        return .waitingToAppear(in: app)
    }

    private func tap(_ tab: Tab) {
        item(for: tab).tapWhenHittable()
    }

    private func item(for tab: Tab) -> XCUIElement {
        if UIDevice.current.userInterfaceIdiom == .pad {
            // A cell in the sidebar or a button in the top tab bar, whichever the iPad shows
            app.descendants(matching: .any).matching(identifier: tab.identifier).firstMatch
        } else {
            // The iPhone tab bar's buttons have no identifiers until the selected tab first changes (see `AccessibilityID.Tab`)
            app.tabBars.buttons.element(boundBy: shownTabs.firstIndex(of: tab) ?? 0)
        }
    }

    private var shownTabs: [Tab] {
        let isShowingBuses = app.tabBars.buttons.count == Tab.allCases.count
        return isShowingBuses ? Tab.allCases : Tab.allCases.filter { $0 != .buses }
    }
}

extension Page {
    var tabBar: TabBar { TabBar(app: app) }
}
