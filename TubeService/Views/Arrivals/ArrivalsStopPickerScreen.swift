import DataStores
import Models
import PresentationViews
import Shared
import SwiftUI

@MainActor
struct ArrivalsStopPickerScreen: View {

    @Environment(Navigator.self) private var navigator
    @Environment(StationsDataStore.self) private var stations
    @Environment(LocationDataStore.self) private var location
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @AppStorage(
        UserDefaults.Keys.userPreferences.rawValue,
        store: AppDependencies.current.userDefaults.value
    )
    private var userPreferences: UserPreferences = .default

    @AppStorage(
        UserDefaults.Keys.featureFlags.rawValue,
        store: AppDependencies.current.userDefaults.value
    )
    private var featureFlags: FeatureFlags = .default

    private static let maxNearby = 9
    private static let maxRecents = 3

    @State private var searchText = ""
    @State private var isSearchPresented = false

    // MARK: - Layout

    var body: some View {
        ArrivalsStopPickerView(
            content: content,
            locationAccess: location.locationAccess,
            onAction: handleAction
        )
        .navigationTitle(Text(navigationTitle))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $searchText,
            isPresented: $isSearchPresented,
            placement: .alwaysVisible(in: horizontalSizeClass),
            prompt: Text(L10n.searchPrompt)
        )
        .autocorrectionDisabled()
        .refreshable {
            location.refreshCurrentLocation()
        }
        .detectsLocationChanges()
    }

    private var navigationTitle: LocalizedStringResource {
        featureFlags.isBusesEnabled ? L10n.trainsNavigationTitle : L10n.arrivalsNavigationTitle
    }

    private var content: ArrivalsStopPickerView.Content {
        if searchText.trimmed().isEmpty {
            .browse(
                favourites: favouriteStations.map { StopRow(station: $0) },
                recents: recentRows,
                nearby: location.nearestStations.prefix(Self.maxNearby).map(StopRow.init)
            )
        } else {
            .searchResults(
                searchTerm: searchText,
                stations: stations.filteredStations(matchingName: searchText).map { StopRow(station: $0) }
            )
        }
    }

    private var favouriteStations: [Station] {
        stations.allLondon.favourites(matching: userPreferences.favouriteStops)
    }

    private var recentRows: [StopRow] {
        let favouriteIDs = Set(favouriteStations.map(\.id))
        return userPreferences.recentlySelectedStations
            .filter { !favouriteIDs.contains($0) }
            .compactMap { stations.station(forID: $0) }
            .prefix(Self.maxRecents)
            .map { StopRow(station: $0) }
    }

    private func handleAction(_ action: ArrivalsStopPickerView.Action) {
        switch action {
        case .tappedStation(let station):
            navigator.push(.station(.arrivals(station)))
        case .tappedFindStation:
            isSearchPresented = true
        case .tappedRefreshNearby:
            location.refreshCurrentLocation()
        case .tappedClearRecents:
            userPreferences.clearRecentlySelectedStations()
        case .removeRecent(let stationID):
            userPreferences.removeRecentlySelectedStation(stationID)
        case .reorderFavourites(let stationIDs):
            userPreferences.reorderFavouriteStops(stationIDs.map { .station(id: $0) })
        case .removeFavourites(let stationIDs):
            userPreferences.removeFavouriteStops(stationIDs.map { .station(id: $0) })
        }
    }
}


// MARK: - Previews

#if DEBUG
    #Preview {
        PreviewEnvironment(withNavigationHost: true) {
            ArrivalsStopPickerScreen()
        }
    }
#endif
