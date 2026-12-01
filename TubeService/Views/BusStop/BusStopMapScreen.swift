import DataStores
import Models
import PresentationViews
import SwiftUI

@MainActor
struct BusStopMapScreen: View {

    let place: BusStopMapView.Place?

    @Environment(Navigator.self) private var navigator
    @Environment(LocationDataStore.self) private var location
    @Environment(\.dismiss) private var dismiss

    static let centralLondon = LocationCoordinate(lat: 51.5080, lon: -0.1281)
    private static let maxVisibleAreaSide: Double = 2_000
    private static let loadedMargin = 0.25
    private static let maxStops = 250

    @State private var pins = BusStopMapView.Pins.stops([])

    // MARK: - Layout

    var body: some View {
        BusStopMapView(
            center: place?.coordinate ?? location.currentLocationCoordinate ?? Self.centralLondon,
            place: place,
            pins: pins,
            onAction: handleAction
        )
        .navigationTitle(Text(L10n.busStopMapTitle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            CloseToolbarItem()
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    dismiss()
                } label: {
                    Label(L10n.busStopMapCollapseButtonTitle, systemImage: "arrow.down.right.and.arrow.up.left")
                }
                .buttonStyle(.glassProminent)
            }
        }
        .zoomTransition(from: .busStopMap(around: place?.name))
    }

    private func handleAction(_ action: BusStopMapView.Action) {
        switch action {
        case .changedVisibleArea(let visibleArea):
            loadStops(in: visibleArea)
        case .tappedStop(let stop):
            navigator.push(.busStop(.arrivals(stop)))
        }
    }

    private func loadStops(in visibleArea: LocationBounds) {
        guard visibleArea.longerSide <= Self.maxVisibleAreaSide else {
            pins = .zoomedOut
            return
        }
        pins = .stops(
            BusStopDatabase.london.stops(in: visibleArea.expanded(by: Self.loadedMargin), limit: Self.maxStops)
        )
    }
}


// MARK: - Previews

#if DEBUG
    #Preview {
        PreviewEnvironment(withNavigationHost: true) {
            BusStopMapScreen(place: nil)
        }
    }
#endif
