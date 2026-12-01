import MapKit
import Models
import SwiftUI

/// A small map of the nearby stops that opens the full map.
struct NearbyMap<Stop: MapStop, Pin: MapContent>: View {
    let stops: [Stop]
    let center: LocationCoordinate
    let place: BusStopMapView.Place?
    let initialSpan: Double
    let transitionSource: NavigationTransitionSource
    let onTap: () -> Void
    @MapContentBuilder let pin: (Stop) -> Pin

    @State private var position: MapCameraPosition = .automatic

    private var preferredPosition: MapCameraPosition {
        guard stops.isEmpty else { return .automatic }
        return .region(
            MKCoordinateRegion(
                center: center.toCLLocation().coordinate,
                latitudinalMeters: initialSpan,
                longitudinalMeters: initialSpan
            )
        )
    }

    var body: some View {
        // Scrolling the list over a draggable map would keep catching the map instead
        Map(position: $position, interactionModes: []) {
            if let place {
                Marker(place.name.title, coordinate: place.coordinate.toCLLocation().coordinate)
            } else {
                UserAnnotation()
            }
            ForEach(stops) { stop in
                pin(stop)
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .accessibilityHidden(true)
        .onChange(of: preferredPosition, initial: true) {
            position = preferredPosition
        }
        .frame(height: 160)
        .overlay {
            Button(action: onTap) {
                Color.clear
                    .contentShape(.rect)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .glassEffect(.regular.tint(.accentColor), in: .circle)
                            .padding(8)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(.busStopMapButtonTitle))
        }
        .navigationTransitionSource(transitionSource)
    }
}
