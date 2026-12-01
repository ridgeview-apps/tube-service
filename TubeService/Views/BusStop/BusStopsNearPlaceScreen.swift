import DataStores
import Models
import PresentationViews
import SwiftUI

@MainActor
struct BusStopsNearPlaceScreen: View {

    let place: LocationName

    @Environment(Navigator.self) private var navigator
    @Environment(AppDataStore.self) private var appData

    private static let maxPlaces = 30
    private static let maxPlaceDistance: Double = 500

    @State private var status = BusStopsNearPlaceView.Status.loading

    // MARK: - Layout

    var body: some View {
        BusStopsNearPlaceView(status: status, onAction: handleAction)
            .navigationTitle(place.title)
            .navigationSubtitle(place.subtitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseToolbarItem() }
            .task {
                guard case .loading = status else { return }
                await loadStops()
            }
    }

    private func loadStops() async {
        status = .loading
        do {
            let center = try await appData.busPlaceSearch.locationCoordinate(for: place)
            let places = BusStopDatabase.london.nearbyPlaces(
                to: center,
                within: Self.maxPlaceDistance,
                limit: Self.maxPlaces
            )
            status = .loaded(BusStopMapView.Place(name: place, coordinate: center), places: places)
        } catch is CancellationError {
            return
        } catch {
            status = .failed
        }
    }

    private func handleAction(_ action: BusStopsNearPlaceView.Action) {
        switch action {
        case .tappedStop(let stop):
            navigator.push(.busStop(.arrivals(stop)))
        case .tappedMap:
            guard case .loaded(let mapPlace, _) = status else { return }
            navigator.push(.busStop(.map(around: mapPlace)))
        case .tappedRetry:
            Task { await loadStops() }
        }
    }
}
