import Models
import Testing

@testable import PresentationViews

struct BusPlaceAreaTests {

    @Test
    func namesInMoreThanOneAreaNeedTheirArea() {
        let places = places([
            ("Abbey Road", "St Johns Wood"),
            ("Angel Station", "Islington"),
            ("Abbey Road", "West Ham"),
            ("Abbey Road", "West Ham")
        ])

        #expect(places.namesInSeveralAreas == ["Abbey Road"])
    }

    @Test
    func namesRepeatedInOneAreaDoNot() {
        let places = places([("Essex Road Station", "Islington"), ("Essex Road Station", "Islington")])

        #expect(places.namesInSeveralAreas.isEmpty)
    }

    @Test
    func aPlaceWithNoAreaIsInADifferentArea() {
        let places = places([("Forest Road", nil), ("Forest Road", "Upper Walthamstow")])

        #expect(places.namesInSeveralAreas == ["Forest Road"])
    }

    private func places(_ namesAndAreas: [(name: String, area: String?)]) -> [BusPlace] {
        namesAndAreas.enumerated()
            .map { index, place in
                NearbyBusStop(
                    BusStop(
                        id: "\(index)",
                        name: place.name,
                        locality: place.area,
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
