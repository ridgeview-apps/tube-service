import DataStores
import Models
import PresentationViews
import Shared
import SwiftUI

@MainActor
struct BusStopsScreen: View {

    @Environment(Navigator.self) private var navigator
    @Environment(LocationDataStore.self) private var location
    @Environment(AppDataStore.self) private var appData
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @AppStorage(
        UserDefaults.Keys.userPreferences.rawValue,
        store: AppDependencies.current.userDefaults.value
    )
    private var userPreferences: UserPreferences = .default

    @AppStorage(
        UserDefaults.Keys.newFeatureBadges.rawValue,
        store: AppDependencies.current.userDefaults.value
    )
    private var newFeatureBadges: NewFeatureBadges = .default

    private static let maxNearbyPlaces = 30
    private static let maxPlaceDistance: Double = 500

    @State private var searchText = ""
    @State private var isSearchPresented = false

    // MARK: - Layout

    var body: some View {
        content
            .navigationTitle(Text(L10n.busesNavigationTitle))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchText,
                isPresented: $isSearchPresented,
                placement: .alwaysVisible(in: horizontalSizeClass),
                prompt: Text(L10n.searchPromptBuses)
            )
            .autocorrectionDisabled()
            .refreshable {
                location.refreshCurrentLocation()
            }
            .detectsLocationChanges()
            .onAppear {
                newFeatureBadges.recordUsed(.buses)
            }
            .onChange(of: placeQuery, initial: true) { _, newPlaceQuery in
                if let newPlaceQuery {
                    appData.busPlaceSearch.searchForPlaces(matching: newPlaceQuery)
                }
            }
    }

    @ViewBuilder private var content: some View {
        if searchText.trimmed().isEmpty {
            let nearby = nearbyPlaces
            BusStopsView(
                favourites: favouriteStops,
                recents: recentStops,
                nearby: nearby,
                userLocation: location.currentLocationCoordinate,
                mapPlaces: location.currentLocationCoordinate == nil ? nearbyPlaces(to: mapCenter) : nearby,
                locationAccess: location.locationAccess,
                onAction: handleBusStopsAction
            )
        } else {
            BusStopSearchResultsView(
                searchTerm: searchText,
                results: searchResults,
                onAction: handleSearchAction
            )
        }
    }

    private var nearbyPlaces: [BusPlace] {
        guard let coordinate = location.currentLocationCoordinate else { return [] }
        return nearbyPlaces(to: coordinate)
    }

    private var mapCenter: LocationCoordinate {
        location.currentLocationCoordinate ?? .centralLondon
    }

    private func nearbyPlaces(to coordinate: LocationCoordinate) -> [BusPlace] {
        BusStopDatabase.london.nearbyPlaces(to: coordinate, within: Self.maxPlaceDistance, limit: Self.maxNearbyPlaces)
    }

    private var searchResults: BusStopSearchResultsView.Results {
        let database = BusStopDatabase.london
        let coordinate = location.currentLocationCoordinate
        if let stopCode = BusStop.stopCode(in: searchText) {
            return .stopsWithCode(database.stops(code: stopCode))
        }
        if let route = database.route(matching: searchText) {
            return .stopsOnRoute(route, places: database.places(onRoute: route, near: coordinate))
        }
        return .places(mapPlaces)
    }

    private var placeQuery: String? {
        let query = searchText.trimmed()
        let isStopOrRoute = BusStop.stopCode(in: query) != nil || BusStopDatabase.london.route(matching: query) != nil
        guard !query.isEmpty && !isStopOrRoute else { return nil }
        return query
    }

    private var mapPlaces: [LocationName]? {
        let placeSearch = appData.busPlaceSearch
        let isLoadingFirstPlaces = placeSearch.results.isEmpty && placeSearch.completedQuery != placeQuery
        guard placeQuery != nil && !isLoadingFirstPlaces else { return nil }
        return placeSearch.results
    }

    private var favouriteStops: [BusStop] {
        BusStopDatabase.london.stops(ids: userPreferences.favouriteStops.busStopIDs)
    }

    private var recentStops: [BusStop] {
        let favouriteIDs = Set(userPreferences.favouriteStops.busStopIDs)
        let recentIDs = userPreferences.recentlySelectedBusStops.filter { !favouriteIDs.contains($0) }
        return BusStopDatabase.london.stops(ids: recentIDs)
    }

    private func handleBusStopsAction(_ action: BusStopsView.Action) {
        switch action {
        case .tappedStop(let stop):
            navigator.push(.busStop(.arrivals(stop)))
        case .tappedMap:
            location.requestLocationAccessIfNotAsked()
            navigator.push(.busStop(.map(around: nil)))
        case .tappedFindStop:
            isSearchPresented = true
        case .tappedRefreshNearby:
            location.refreshCurrentLocation()
        case .tappedClearRecents:
            userPreferences.clearRecentlySelectedBusStops()
        case .removeRecent(let stopID):
            userPreferences.removeRecentlySelectedBusStop(stopID)
        case .reorderFavourites(let stopIDs):
            userPreferences.reorderFavouriteStops(stopIDs.map { .busStop(id: $0) })
        case .removeFavourites(let stopIDs):
            userPreferences.removeFavouriteStops(stopIDs.map { .busStop(id: $0) })
        }
    }

    private func handleSearchAction(_ action: BusStopSearchResultsView.Action) {
        switch action {
        case .tappedStop(let stop):
            navigator.push(.busStop(.arrivals(stop)))
        case .tappedPlace(let place):
            navigator.push(.busStop(.nearPlace(place)))
        }
    }
}


// MARK: - Previews

#if DEBUG
    #Preview {
        PreviewEnvironment(withNavigationHost: true) {
            BusStopsScreen()
        }
    }
#endif
