import MapKit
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
        case zoomedOut
    }

    public struct Place: Hashable, Sendable {
        public let name: LocationName
        public let coordinate: LocationCoordinate

        public init(name: LocationName, coordinate: LocationCoordinate) {
            self.name = name
            self.coordinate = coordinate
        }
    }

    let place: Place?
    let pins: Pins
    let onAction: (Action) -> Void

    @State private var position: MapCameraPosition
    @State private var selectedStopID: BusStop.ID?
    @State private var camera: MapCamera?
    @State private var cardFrame: CGRect = .zero

    static let initialSpan: Double = 800
    private static let pinClearance: CGFloat = 32
    private var stops: [BusStop] {
        guard case .stops(let stops) = pins else { return [] }
        return stops
    }

    private var selectedStop: BusStop? {
        stops.first { $0.id == selectedStopID }
    }

    public init(center: LocationCoordinate, place: Place? = nil, pins: Pins, onAction: @escaping (Action) -> Void) {
        self.place = place
        self.pins = pins
        self.onAction = onAction
        let region = MKCoordinateRegion(
            center: center.toCLLocation().coordinate,
            latitudinalMeters: Self.initialSpan,
            longitudinalMeters: Self.initialSpan
        )
        _position = State(initialValue: .region(region))
    }

    public var body: some View {
        MapReader { proxy in
            Map(position: $position, selection: $selectedStopID) {
                UserAnnotation()
                if let place {
                    Marker(place.name.title, coordinate: place.coordinate.toCLLocation().coordinate)
                }
                ForEach(stops) { stop in
                    BusStopPin(stop: stop, isSelected: stop.id == selectedStopID)
                        .tag(stop.id)
                }
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            .onMapCameraChange(frequency: .onEnd) { context in
                camera = context.camera
                onAction(.changedVisibleArea(LocationBounds(context.region)))
            }
            .safeAreaInset(edge: .top) {
                if pins == .zoomedOut {
                    zoomInButton
                }
            }
            .overlay(alignment: .bottom) {
                ZStack {
                    if let selectedStop {
                        stopCard(for: selectedStop)
                            .id(selectedStop.id)
                    }
                }
                .animation(.snappy, value: selectedStop?.id)
                .onGeometryChange(for: CGRect.self) { geometry in
                    geometry.frame(in: .global)
                } action: { frame in
                    cardFrame = frame
                }
            }
            .onChange(of: selectedStopID) {
                revealSelectedStop(with: proxy)
            }
            .onChange(of: cardFrame) {
                revealSelectedStop(with: proxy)
            }
            .sensoryFeedback(.selection, trigger: selectedStopID) { _, newStopID in
                newStopID != nil
            }
        }
    }

    private func revealSelectedStop(with proxy: MapProxy) {
        // MapProxy's conversions to a named space come out offset from SwiftUI's frames; .global agrees.
        let space = GlobalCoordinateSpace.global
        guard let selectedStop, var camera, !cardFrame.isEmpty,
            let pinPoint = proxy.convert(selectedStop.location.toCLLocation().coordinate, to: space),
            let distance = BusStopCardReveal.distance(
                pinAt: pinPoint.y,
                aboveCardAt: cardFrame.minY,
                clearance: Self.pinClearance
            ),
            let centrePoint = proxy.convert(camera.centerCoordinate, to: space),
            let revealingCentre = proxy.convert(
                CGPoint(x: centrePoint.x, y: centrePoint.y + distance),
                from: space
            )
        else { return }
        camera.centerCoordinate = revealingCentre
        withAnimation(.snappy) {
            position = .camera(camera)
        }
    }

    private var zoomInButton: some View {
        Button(action: zoomIn) {
            Label {
                Text(.busStopMapZoomIn)
            } icon: {
                Image(systemName: "plus.magnifyingglass")
            }
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(.tint)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive())
        .padding(.top, 8)
    }

    private func zoomIn() {
        guard let camera else { return }
        let region = MKCoordinateRegion(
            center: camera.centerCoordinate,
            latitudinalMeters: Self.initialSpan,
            longitudinalMeters: Self.initialSpan
        )
        withAnimation(.snappy) {
            position = .region(region)
        }
    }

    private func stopCard(for stop: BusStop) -> some View {
        Button {
            onAction(.tappedStop(stop))
        } label: {
            HStack(spacing: 12) {
                BusStopCell(stop: stop)
                Image(systemName: "chevron.forward")
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))
        .padding()
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

enum BusStopCardReveal {
    static func distance(pinAt pinY: CGFloat, aboveCardAt cardTop: CGFloat, clearance: CGFloat) -> CGFloat? {
        let lowestClearY = cardTop - clearance
        guard pinY > lowestClearY else { return nil }
        return pinY - lowestClearY
    }
}

private extension LocationBounds {
    init(_ region: MKCoordinateRegion) {
        self.init(
            center: LocationCoordinate(lat: region.center.latitude, lon: region.center.longitude),
            latitudeDelta: region.span.latitudeDelta,
            longitudeDelta: region.span.longitudeDelta
        )
    }
}

// MARK: - Previews

private struct Previewer: View {
    var center = LocationCoordinate(lat: 51.530823, lon: -0.123821)
    var isZoomedOut = false

    @State private var visibleArea: LocationBounds?

    private var pins: BusStopMapView.Pins {
        guard !isZoomedOut else { return .zoomedOut }
        guard let visibleArea else { return .stops([]) }
        return .stops(BusStopDatabase.london.stops(in: visibleArea, limit: 250))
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

#Preview("Zoomed out") {
    Previewer(isZoomedOut: true)
}
