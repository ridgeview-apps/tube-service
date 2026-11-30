import Models
import Testing

@testable import PresentationViews

struct BusPlaceRepeatedNamesTests {

    @Test
    func namesOfMoreThanOnePlaceRepeat() {
        let places = places(named: ["Abbey Road", "Angel Station", "Abbey Road", "Abbey Road"])

        #expect(places.repeatedNames == ["Abbey Road"])
    }

    @Test
    func uniqueNamesDoNotRepeat() {
        let places = places(named: ["Abbey Road", "Angel Station"])

        #expect(places.repeatedNames.isEmpty)
    }

    private func places(named names: [String]) -> [BusPlace] {
        names.enumerated()
            .map { index, name in
                NearbyBusStop(
                    BusStop(
                        id: "\(index)",
                        name: name,
                        locality: nil,
                        letter: nil,
                        towards: nil,
                        stopCode: nil,
                        stopAreaID: nil,
                        location: LocationCoordinate(lat: 51.5 + Double(index) * 0.01, lon: -0.12),
                        bearing: nil,
                        isHailAndRide: false,
                        routes: []
                    ),
                    distance: nil
                )
            }
            .groupedByPlace()
    }
}
