import Models
import PresentationViews
import Shared
import SwiftUI

struct RootScreen: View {

    @Environment(AppNavigator.self) private var appNavigator
    @Environment(\.adaptableTabBarPlacement) private var adaptableTabBarPlacement

    @AppStorage(
        UserDefaults.Keys.featureFlags.rawValue,
        store: AppDependencies.current.userDefaults.value
    )
    private var featureFlags: FeatureFlags = .default

    var body: some View {
        @Bindable var appNavigator = appNavigator
        TabView(selection: $appNavigator.selectedTab) {
            lineStatusTab
            journeyPlannerTab
            liveArrivalsTab
            if featureFlags.isBusesEnabled {
                busesTab
            }
            mapsTab
        }
        .tabViewStyle(.sidebarAdaptable)
        .defaultAdaptableTabBarPlacement(adaptableTabBarPlacement)
        .systemStatusRefreshable()
        .onChange(of: featureFlags.isBusesEnabled) { _, isBusesEnabled in
            if !isBusesEnabled && appNavigator.selectedTab == .buses {
                appNavigator.selectedTab = .arrivals
            }
        }
    }

    private var lineStatusTab: some TabContent<AppTab> {
        Tab(value: AppTab.lineStatus) {
            NavigationHost(navigator: appNavigator.lineStatus) {
                LineStatusScreen()
                    .toolbar { SettingsToolbarItem() }
            }
        } label: {
            Label(L10n.lineStatusTabTitle, systemImage: "info.circle")
        }
        .accessibilityIdentifier(AccessibilityID.Tab.lineStatus)
    }

    private var journeyPlannerTab: some TabContent<AppTab> {
        Tab(value: AppTab.journeyPlanner) {
            NavigationHost(navigator: appNavigator.journeyPlanner) {
                JourneyPlannerScreen()
                    .toolbar { SettingsToolbarItem() }
            }
        } label: {
            Label(L10n.journeyPlannerTabTitle, systemImage: "arrow.triangle.swap")
        }
        .accessibilityIdentifier(AccessibilityID.Tab.journeyPlanner)
    }

    private var liveArrivalsTab: some TabContent<AppTab> {
        Tab(value: AppTab.arrivals) {
            NavigationHost(navigator: appNavigator.arrivals) {
                ArrivalsStopPickerScreen()
                    .toolbar { SettingsToolbarItem() }
            }
        } label: {
            Label(arrivalsTabTitle, systemImage: arrivalsTabImage)
        }
        .accessibilityIdentifier(AccessibilityID.Tab.arrivals)
    }

    private var arrivalsTabTitle: LocalizedStringResource {
        featureFlags.isBusesEnabled ? L10n.trainsTabTitle : L10n.arrivalsTabTitle
    }

    private var arrivalsTabImage: String {
        featureFlags.isBusesEnabled ? "tram.fill.tunnel" : "tram"
    }

    private var busesTab: some TabContent<AppTab> {
        Tab(value: AppTab.buses) {
            NavigationHost(navigator: appNavigator.buses) {
                BusStopsScreen()
                    .toolbar { SettingsToolbarItem() }
            }
        } label: {
            Label(L10n.busesTabTitle, systemImage: "bus.doubledecker")
        }
        .accessibilityIdentifier(AccessibilityID.Tab.buses)
    }

    private var mapsTab: some TabContent<AppTab> {
        Tab(value: AppTab.maps) {
            NavigationHost(navigator: appNavigator.maps) {
                MapsScreen()
                    .toolbar { SettingsToolbarItem() }
            }
        } label: {
            Label(L10n.mapsTabTitle, systemImage: "map")
        }
        .accessibilityIdentifier(AccessibilityID.Tab.maps)
    }
}


// MARK: - Previews

#if DEBUG
    #Preview {
        PreviewEnvironment {
            RootScreen()
        }
    }
#endif
