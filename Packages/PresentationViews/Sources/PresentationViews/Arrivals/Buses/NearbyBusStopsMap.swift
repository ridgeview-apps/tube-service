import Models
import SwiftUI

struct NearbyBusStopsMap: View {
    let places: [BusPlace]
    let center: LocationCoordinate
    var place: BusStopMapView.Place?
    let onTap: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        NearbyMap(
            stops: places.flatMap(\.stops).map(\.stop),
            center: center,
            place: place,
            initialSpan: BusStopMapView.initialSpan,
            transitionSource: .busStopMap(around: place?.name),
            onTap: onTap
        ) { stop in
            BusStopPin(stop: stop, locale: locale)
        }
    }
}
