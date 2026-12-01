import Models
import SwiftUI

enum BusStopDestination: Hashable {
    case arrivals(BusStop)
    case info(BusStop)
    case map
    case nearPlace(LocationName)

    @MainActor
    @ViewBuilder
    var screen: some View {
        switch self {
        case .arrivals(let stop):
            BusStopArrivalsScreen(stop: stop)
        case .info(let stop):
            BusStopInfoScreen(stop: stop)
        case .map:
            BusStopMapScreen()
        case .nearPlace(let place):
            BusStopsNearPlaceScreen(place: place)
        }
    }
}
