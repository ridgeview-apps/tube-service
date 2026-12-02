import Models
import SwiftUI

struct NearbyBusStopsMap: View {
    let places: [BusPlace]
    var userLocation: LocationCoordinate?
    var place: MapPlace?
    let onTap: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        NearbyMap(
            stops: places.flatMap(\.stops).map(\.stop),
            center: place?.coordinate ?? userLocation ?? .centralLondon,
            userLocation: userLocation,
            place: place,
            initialSpan: BusStopMapView.initialSpan,
            transitionSource: .busStopMap(around: place?.name),
            onTap: onTap
        ) { stop in
            BusStopPin(stop: stop, locale: locale)
        }
    }
}
