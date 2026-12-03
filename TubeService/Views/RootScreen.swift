import Models
import PresentationViews
import Shared
import SwiftUI

struct RootScreen: View {

    @Environment(AppNavigator.self) private var appNavigator
    @Environment(\.adaptableTabBarPlacement) private var adaptableTabBarPlacement
    @Environment(\.clock) private var clock

    @AppStorage(
        UserDefaults.Keys.featureFlags.rawValue,
        store: AppDependencies.current.userDefaults.value
    )
    private var featureFlags: FeatureFlags = .default

    @AppStorage(
        UserDefaults.Keys.newFeatureBadges.rawValue,
        store: AppDependencies.current.userDefaults.value
    )
    private var newFeatureBadges: NewFeatureBadges = .default

    var body: some View {
        @Bindable var appNavigator = appNavigator
        TabView(selection: $appNavigator.selectedTab) {
            lineStatusTab
            journeyPlannerTab
            trainsTab
            if featureFlags.isBusesEnabled {
                busesTab
            }
            mapsTab
        }
        .tabViewStyle(.sidebarAdaptable)
        .defaultAdaptableTabBarPlacement(adaptableTabBarPlacement)
        .systemStatusRefreshable()
        .onAppear(perform: recordBusesTabSeen)
        .onChange(of: featureFlags.isBusesEnabled) { _, isBusesEnabled in
            recordBusesTabSeen()
            if !isBusesEnabled && appNavigator.selectedTab == .buses {
                appNavigator.selectedTab = .trains
            }
        }
        .onChange(of: appNavigator.selectedTab) { _, selectedTab in
            if selectedTab == .buses {
                newFeatureBadges.recordUsed(.buses)
            }
        }
    }

    private var showsBusesBadge: Bool {
        newFeatureBadges.showsBadge(for: .buses, now: clock.now)
    }

    private func recordBusesTabSeen() {
        guard featureFlags.isBusesEnabled else { return }
        newFeatureBadges.recordSeen(.buses, at: clock.now)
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

    private var trainsTab: some TabContent<AppTab> {
        Tab(value: AppTab.trains) {
            NavigationHost(navigator: appNavigator.trains) {
                StationsScreen()
                    .toolbar { SettingsToolbarItem() }
            }
        } label: {
            Label(arrivalsTabTitle, systemImage: arrivalsTabImage)
        }
        .accessibilityIdentifier(AccessibilityID.Tab.trains)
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
        .badge(showsBusesBadge ? Text(L10n.globalNew) : nil)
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
