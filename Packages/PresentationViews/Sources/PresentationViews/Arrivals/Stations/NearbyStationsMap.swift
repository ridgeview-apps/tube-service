import Models
import SwiftUI

struct NearbyStationsMap: View {
    let stations: [Station]
    let center: LocationCoordinate
    let onTap: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        NearbyMap(
            stops: stations,
            center: center,
            place: nil,
            initialSpan: StationMapView.initialSpan,
            transitionSource: .stationMap,
            onTap: onTap
        ) { station in
            StationPin(station: station, locale: locale)
        }
    }
}
