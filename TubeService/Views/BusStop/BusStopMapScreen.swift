import DataStores
import Models
import PresentationViews
import SwiftUI

@MainActor
struct BusStopMapScreen: View {

    let place: MapPlace?

    @Environment(Navigator.self) private var navigator
    @Environment(LocationDataStore.self) private var location
    @Environment(\.dismiss) private var dismiss

    private static let maxStopsAreaSide: Double = 1_500
    private static let maxDotsAreaSide: Double = 4_000
    private static let loadedMargin = 0.25
    private static let maxStops = 400
    private static let maxDotStops = 2_500

    @State private var pins = BusStopMapView.Pins.stops([])

    // MARK: - Layout

    var body: some View {
        Group {
            if place == nil && location.isCurrentLocationPending {
                ProgressView(L10n.locationDetectionFinding)
            } else {
                BusStopMapView(
                    center: place?.coordinate ?? location.currentLocationCoordinate ?? .centralLondon,
                    place: place,
                    pins: pins,
                    onAction: handleAction
                )
            }
        }
        .navigationTitle(Text(L10n.busStopMapTitle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            CloseToolbarItem()
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    dismiss()
                } label: {
                    Label(L10n.stopMapCollapseButtonTitle, systemImage: "arrow.down.right.and.arrow.up.left")
                }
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
        if visibleArea.shorterSide <= Self.maxStopsAreaSide {
            pins = .stops(
                BusStopDatabase.london.stops(in: visibleArea.expanded(by: Self.loadedMargin), limit: Self.maxStops)
            )
        } else if visibleArea.shorterSide <= Self.maxDotsAreaSide {
            pins = .dots(placeStops(in: visibleArea))
        } else {
            pins = .zoomedOut
        }
    }

    // A dot per place, not per stop, halves the pins, and the stops either side of a road overlap at this zoom anyway.
    private func placeStops(in visibleArea: LocationBounds) -> [BusStop] {
        BusStopDatabase.london.stops(in: visibleArea, limit: Self.maxDotStops)
            .map { BusPlace.Stop($0, distance: nil) }
            .groupedByPlace()
            .compactMap { $0.stops.first?.stop }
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
