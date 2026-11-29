import Models
import Testing

@testable import PresentationViews

struct NearbyBusPlacesPrefixTests {

    @Test
    func keepsPlacesUntilTheNextWouldPassTheLimit() {
        let nearby = places(stopCounts: [2, 1, 2])

        #expect(nearby.prefix(fittingStopRows: 4).map(\.id) == ["0-0", "1-0"])
    }

    @Test
    func keepsAPlaceThatFillsTheLimitExactly() {
        let nearby = places(stopCounts: [2, 2, 1])

        #expect(nearby.prefix(fittingStopRows: 4).map(\.id) == ["0-0", "1-0"])
    }

    @Test
    func stopsAtTheFirstPlaceThatDoesNotFit() {
        let nearby = places(stopCounts: [3, 2, 1])

        #expect(nearby.prefix(fittingStopRows: 4).map(\.id) == ["0-0"])
    }

    @Test
    func countsACollapsedPlaceByItsVisibleStops() {
        let nearby = places(stopCounts: [6, 2])

        #expect(nearby.prefix(fittingStopRows: 4).map(\.id) == ["0-0", "1-0"])
    }

    @Test
    func alwaysKeepsTheNearestPlace() {
        let nearby = places(stopCounts: [3, 1])

        #expect(nearby.prefix(fittingStopRows: 2).map(\.id) == ["0-0"])
    }

    @Test
    func noPlacesGivesNoPlaces() {
        #expect([NearbyBusPlace]().prefix(fittingStopRows: 4).isEmpty)
    }

    private func places(stopCounts: [Int]) -> [NearbyBusPlace] {
        stopCounts.enumerated()
            .flatMap { placeIndex, stopCount in
                (0..<stopCount).map { stopIndex in
                    NearbyBusStop(
                        stop(id: "\(placeIndex)-\(stopIndex)", name: "Place \(placeIndex)"),
                        distance: Double(placeIndex * 100 + stopIndex)
                    )
                }
            }
            .groupedByPlace()
    }

    private func stop(id: String, name: String) -> BusStop {
        BusStop(
            id: id,
            name: name,
            locality: nil,
            letter: nil,
            towards: nil,
            stopCode: nil,
            stopAreaID: nil,
            location: LocationCoordinate(lat: 51.5, lon: -0.12),
            bearing: nil,
            isHailAndRide: false,
            routes: []
        )
    }
}
