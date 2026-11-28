import Models
import SwiftUI

enum BusStopDestination: Hashable {
    case arrivals(BusStop)
    case info(BusStop)
    case map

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
        }
    }
}
