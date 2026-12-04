import MapKit
import Models
import SwiftUI

protocol MapStop: Identifiable, Hashable, Sendable {
    var location: LocationCoordinate { get }
}

enum MapPins<Stop: MapStop>: Hashable {
    case stops([Stop])
    case zoomedOut
}

public struct MapPlace: Hashable, Sendable {
    public let name: LocationName
    public let coordinate: LocationCoordinate

    public init(name: LocationName, coordinate: LocationCoordinate) {
        self.name = name
        self.coordinate = coordinate
    }
}

/// A map of stops that reports the area on screen whenever it stops moving, for the caller to load its stops. Tapping a pin
/// shows the stop's card, which opens the stop. With VoiceOver on, a pin opens its stop directly.
struct StopMapView<Stop: MapStop, Pin: MapContent, Card: View>: View {

    enum Action: Sendable {
        case changedVisibleArea(LocationBounds)
        case tappedStop(Stop)
    }

    let place: MapPlace?
    let pins: MapPins<Stop>
    let initialSpan: Double
    let zoomInTitle: LocalizedStringResource
    let onAction: (Action) -> Void
    let pin: (Stop, _ isSelected: Bool) -> Pin
    let card: (Stop) -> Card

    @State private var position: MapCameraPosition
    @State private var selectedStopID: Stop.ID?
    @State private var camera: MapCamera?
    @State private var cardFrame: CGRect = .zero

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled

    private static var pinClearance: CGFloat { 32 }

    private var stops: [Stop] {
        guard case .stops(let stops) = pins else { return [] }
        return stops
    }

    private var selectedStop: Stop? {
        stops.first { $0.id == selectedStopID }
    }

    private var pinSelection: Binding<Stop.ID?> {
        Binding {
            selectedStopID
        } set: { stopID in
            if isVoiceOverEnabled, let stop = stops.first(where: { $0.id == stopID }) {
                onAction(.tappedStop(stop))
            } else {
                selectedStopID = stopID
            }
        }
    }

    init(
        center: LocationCoordinate,
        place: MapPlace?,
        pins: MapPins<Stop>,
        initialSpan: Double,
        zoomInTitle: LocalizedStringResource,
        onAction: @escaping (Action) -> Void,
        @MapContentBuilder pin: @escaping (Stop, _ isSelected: Bool) -> Pin,
        @ViewBuilder card: @escaping (Stop) -> Card
    ) {
        self.place = place
        self.pins = pins
        self.initialSpan = initialSpan
        self.zoomInTitle = zoomInTitle
        self.onAction = onAction
        self.pin = pin
        self.card = card
        let region = MKCoordinateRegion(
            center: center.toCLLocation().coordinate,
            latitudinalMeters: initialSpan,
            longitudinalMeters: initialSpan
        )
        _position = State(initialValue: .region(region))
    }

    var body: some View {
        MapReader { proxy in
            Map(position: $position, selection: pinSelection) {
                UserAnnotation()
                if let place {
                    Marker(place.name.title, coordinate: place.coordinate.toCLLocation().coordinate)
                }
                ForEach(stops) { stop in
                    pin(stop, stop.id == selectedStopID)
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
            // Use overlay (not safeAreaInset): changing the map's safe area re-centres it on the user, so the hint toggled in a loop.
            .overlay(alignment: .top) {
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
            .sensoryFeedback(.impact(weight: .medium), trigger: selectedStopID) { _, newStopID in
                newStopID != nil
            }
        }
    }

    private func revealSelectedStop(with proxy: MapProxy) {
        // MapProxy's conversions to a named space come out offset from SwiftUI's frames; .global agrees.
        let space = GlobalCoordinateSpace.global
        guard let selectedStop, var camera, !cardFrame.isEmpty,
            let pinPoint = proxy.convert(selectedStop.location.toCLLocation().coordinate, to: space),
            let distance = MapCardReveal.distance(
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
                Text(zoomInTitle)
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
        .glassEffectOrMaterial(isInteractive: true)
        .padding(.top, 8)
    }

    private func zoomIn() {
        guard let camera else { return }
        let region = MKCoordinateRegion(
            center: camera.centerCoordinate,
            latitudinalMeters: initialSpan,
            longitudinalMeters: initialSpan
        )
        withAnimation(.snappy) {
            position = .region(region)
        }
    }

    private func stopCard(for stop: Stop) -> some View {
        Button {
            onAction(.tappedStop(stop))
        } label: {
            HStack(spacing: 12) {
                card(stop)
                Image(systemName: "chevron.forward")
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .glassEffectOrMaterial(isInteractive: true, in: .rect(cornerRadius: 24))
        .background(.background.opacity(0.6), in: .rect(cornerRadius: 24))
        .padding()
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

enum MapCardReveal {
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
