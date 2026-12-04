import DataStores
import Models
import PresentationViews
import SwiftUI

@MainActor
struct StationMapScreen: View {

    @Environment(Navigator.self) private var navigator
    @Environment(StationsDataStore.self) private var stations
    @Environment(LocationDataStore.self) private var location
    @Environment(\.dismiss) private var dismiss

    private static let maxVisibleAreaSide: Double = 12_000
    private static let loadedMargin = 0.25

    @State private var pins = StationMapView.Pins.stations([])

    // MARK: - Layout

    var body: some View {
        Group {
            if location.isCurrentLocationPending {
                ProgressView(L10n.locationDetectionFinding)
            } else {
                StationMapView(
                    center: location.currentLocationCoordinate ?? .centralLondon,
                    pins: pins,
                    onAction: handleAction
                )
            }
        }
        .navigationTitle(Text(L10n.stationMapTitle))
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
        .zoomTransition(from: .stationMap)
    }

    private func handleAction(_ action: StationMapView.Action) {
        switch action {
        case .changedVisibleArea(let visibleArea):
            loadStations(in: visibleArea)
        case .tappedStation(let station):
            navigator.push(.station(.arrivals(station)))
        }
    }

    private func loadStations(in visibleArea: LocationBounds) {
        guard visibleArea.shorterSide <= Self.maxVisibleAreaSide else {
            pins = .zoomedOut
            return
        }
        pins = .stations(stations.stations(in: visibleArea.expanded(by: Self.loadedMargin)))
    }
}


// MARK: - Previews

#if DEBUG
    #Preview {
        PreviewEnvironment(withNavigationHost: true) {
            StationMapScreen()
        }
    }
#endif
