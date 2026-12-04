import MapKit
import Models
import SwiftUI

let nearbyMapHeight: CGFloat = 160

/// A small map of the nearby stops that opens the full map.
struct NearbyMap<Stop: MapStop, Pin: MapContent>: View {
    let stops: [Stop]
    let center: LocationCoordinate
    let userLocation: LocationCoordinate?
    let place: MapPlace?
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
            } else if let userLocation {
                // Use a static dot (not UserAnnotation): MapKit keeps location updates running while the map exists, even on a hidden tab
                Annotation("", coordinate: userLocation.toCLLocation().coordinate, anchor: .center) {
                    UserLocationDot()
                }
                .annotationTitles(.hidden)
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
        .frame(height: nearbyMapHeight)
        .overlay {
            Button(action: onTap) {
                Color.clear
                    .contentShape(.rect)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.tint)
                            .padding(10)
                            .glassEffectOrMaterial(in: .circle)
                            .padding(8)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(.nearbyMapButtonTitle))
        }
        .navigationTransitionSource(transitionSource)
    }
}

private struct UserLocationDot: View {
    var body: some View {
        Circle()
            .fill(.blue)
            .frame(width: 12, height: 12)
            .padding(3)
            .background(.white, in: .circle)
            .shadow(color: .black.opacity(0.3), radius: 2)
    }
}
