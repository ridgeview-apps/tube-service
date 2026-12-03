import Models
import SwiftUI

/// A map of bus stops that reports the area on screen whenever it stops moving, for the caller to load its stops.
public struct BusStopMapView: View {

    public enum Action: Sendable {
        case changedVisibleArea(LocationBounds)
        case tappedStop(BusStop)
    }

    public enum Pins: Hashable, Sendable {
        case stops([BusStop])
        case dots([BusStop])
        case zoomedOut
    }

    let center: LocationCoordinate
    let place: MapPlace?
    let pins: Pins
    let onAction: (Action) -> Void

    @Environment(\.locale) private var locale

    static let initialSpan: Double = 800

    private var mapPins: MapPins<BusStop> {
        switch pins {
        case .stops(let stops), .dots(let stops): .stops(stops)
        case .zoomedOut: .zoomedOut
        }
    }

    private var pinsAreDots: Bool {
        guard case .dots = pins else { return false }
        return true
    }

    public init(center: LocationCoordinate, place: MapPlace? = nil, pins: Pins, onAction: @escaping (Action) -> Void) {
        self.center = center
        self.place = place
        self.pins = pins
        self.onAction = onAction
    }

    public var body: some View {
        StopMapView(
            center: center,
            place: place,
            pins: mapPins,
            initialSpan: Self.initialSpan,
            zoomInTitle: .busStopMapZoomIn,
            onAction: handleAction
        ) { stop, isSelected in
            BusStopPin(stop: stop, locale: locale, isSelected: isSelected, isDot: pinsAreDots)
        } card: { stop in
            BusStopCell(stop: stop)
        }
    }

    private func handleAction(_ action: StopMapView<BusStop, BusStopPin, BusStopCell>.Action) {
        switch action {
        case .changedVisibleArea(let bounds):
            onAction(.changedVisibleArea(bounds))
        case .tappedStop(let stop):
            onAction(.tappedStop(stop))
        }
    }
}

extension BusStop: MapStop {}

// MARK: - Previews

private struct Previewer: View {
    var center = LocationCoordinate(lat: 51.530823, lon: -0.123821)
    var isZoomedOut = false
    var showsDots = false

    @State private var visibleArea: LocationBounds?

    private var pins: BusStopMapView.Pins {
        guard !isZoomedOut else { return .zoomedOut }
        guard let visibleArea else { return .stops([]) }
        let stops = BusStopDatabase.london.stops(in: visibleArea, limit: 250)
        return showsDots ? .dots(stops) : .stops(stops)
    }

    var body: some View {
        NavigationStack {
            BusStopMapView(center: center, pins: pins) { action in
                switch action {
                case .changedVisibleArea(let bounds):
                    visibleArea = bounds
                case .tappedStop(let stop):
                    print(stop)
                }
            }
            .navigationTitle("Bus stops")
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

#Preview("Dots") {
    Previewer(showsDots: true)
}

#Preview("Zoomed out") {
    Previewer(isZoomedOut: true)
}
