import Models
import SwiftUI

/// A map of stations that reports the area on screen whenever it stops moving, for the caller to load its stations.
public struct StationMapView: View {

    public enum Action: Sendable {
        case changedVisibleArea(LocationBounds)
        case tappedStation(Station)
    }

    public enum Pins: Hashable, Sendable {
        case stations([Station])
        case zoomedOut
    }

    let center: LocationCoordinate
    let pins: Pins
    let onAction: (Action) -> Void

    @Environment(\.locale) private var locale

    static let initialSpan: Double = 2_000

    private var mapPins: MapPins<Station> {
        switch pins {
        case .stations(let stations): .stops(stations)
        case .zoomedOut: .zoomedOut
        }
    }

    public init(center: LocationCoordinate, pins: Pins, onAction: @escaping (Action) -> Void) {
        self.center = center
        self.pins = pins
        self.onAction = onAction
    }

    public var body: some View {
        StopMapView(
            center: center,
            place: nil,
            pins: mapPins,
            initialSpan: Self.initialSpan,
            zoomInTitle: .stationMapZoomIn,
            onAction: handleAction
        ) { station, isSelected in
            StationPin(station: station, locale: locale, isSelected: isSelected)
        } card: { station in
            StationCell(station: station)
        }
    }

    private func handleAction(_ action: StopMapView<Station, StationPin, StationCell>.Action) {
        switch action {
        case .changedVisibleArea(let bounds):
            onAction(.changedVisibleArea(bounds))
        case .tappedStop(let station):
            onAction(.tappedStation(station))
        }
    }
}

extension Station: MapStop {}

// MARK: - Previews

import ModelStubs

private struct Previewer: View {
    var center = LocationCoordinate(lat: 51.530823, lon: -0.123821)
    var isZoomedOut = false

    @State private var visibleArea: LocationBounds?

    private var pins: StationMapView.Pins {
        guard !isZoomedOut else { return .zoomedOut }
        guard let visibleArea else { return .stations([]) }
        return .stations(ModelStubs.stations.filter { visibleArea.contains($0.location) })
    }

    var body: some View {
        NavigationStack {
            StationMapView(center: center, pins: pins) { action in
                switch action {
                case .changedVisibleArea(let bounds):
                    visibleArea = bounds
                case .tappedStation(let station):
                    print(station)
                }
            }
            .navigationTitle("Stations")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview("King's Cross") {
    Previewer()
}

#Preview("Totteridge & Whetstone") {
    Previewer(center: LocationCoordinate(lat: 51.6302, lon: -0.1791))
}

#Preview("Zoomed out") {
    Previewer(isZoomedOut: true)
}
