import MapKit
import Models
import SwiftUI

struct NearbyBusStopsMap: View {
    let places: [BusPlace]
    let center: LocationCoordinate
    var place: BusStopMapView.Place?
    let onTap: () -> Void

    @State private var position: MapCameraPosition = .automatic

    private var preferredPosition: MapCameraPosition {
        guard places.isEmpty else { return .automatic }
        return .region(
            MKCoordinateRegion(
                center: center.toCLLocation().coordinate,
                latitudinalMeters: BusStopMapView.initialSpan,
                longitudinalMeters: BusStopMapView.initialSpan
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
            ForEach(places.flatMap(\.stops), id: \.stop.id) { nearbyStop in
                BusStopPin(stop: nearbyStop.stop)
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
        .navigationTransitionSource(.busStopMap(around: place?.name))
    }
}
