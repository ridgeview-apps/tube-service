import MapKit
import Models
import SwiftUI

struct NearbyBusStopsMap: View {
    let places: [BusPlace]
    let center: LocationCoordinate
    var centerTitle: String?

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
            if let centerTitle {
                Marker(centerTitle, coordinate: center.toCLLocation().coordinate)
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
    }
}
