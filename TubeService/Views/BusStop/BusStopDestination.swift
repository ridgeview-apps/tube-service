import Models
import PresentationViews
import SwiftUI

enum BusStopDestination: Hashable {
    case arrivals(BusStop)
    case info(BusStop)
    case map(around: BusStopMapView.Place?)
    case nearPlace(LocationName)

    @MainActor
    @ViewBuilder
    var screen: some View {
        switch self {
        case .arrivals(let stop):
            BusStopArrivalsScreen(stop: stop)
        case .info(let stop):
            BusStopInfoScreen(stop: stop)
        case .map(let place):
            BusStopMapScreen(place: place)
        case .nearPlace(let place):
            BusStopsNearPlaceScreen(place: place)
        }
    }
}
