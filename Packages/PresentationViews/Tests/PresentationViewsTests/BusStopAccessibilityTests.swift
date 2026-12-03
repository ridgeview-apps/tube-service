import Foundation
import Models
import Testing

@testable import PresentationViews

struct BusStopAccessibilityTests {

    @Test
    func hailAndRideIsReadBeforeTheDirection() {
        let stop = makeStop(letter: "W", towards: "Barnet")

        #expect(stop.accessibilityDescription(locale: Locale(identifier: "en_GB")) == "Stop W, Hail & ride, towards Barnet, Routes 263")
    }

    @Test
    func hailAndRideStandsInForAMissingLetterAndDirection() {
        let stop = makeStop(letter: nil, towards: nil)

        #expect(stop.accessibilityDescription(locale: Locale(identifier: "en_GB")) == "Hail & ride, Routes 263")
    }

    private func makeStop(letter: String?, towards: String?) -> BusStop {
        BusStop(
            id: "490009313W",
            name: "Longland Drive",
            locality: nil,
            letter: letter,
            towards: towards,
            stopCode: nil,
            stopAreaID: nil,
            location: LocationCoordinate(lat: 51.6307, lon: -0.1829),
            bearing: nil,
            isHailAndRide: true,
            routes: ["263"]
        )
    }
}
