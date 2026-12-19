import Foundation
import Models

public extension ModelStubs {

    /// Dated around the UI tests' fixed clock, `UITestScenario.Fixtures.now`: 09:41 on Friday 12 June 2026 in London.
    enum Screenshots {
        public static let lineStatusesToday: [Line] = load("lineStatusesToday")
        public static let lineStatusesFuture: [Line] = load("lineStatusesFuture")
        public static let kingsCrossArrivals: [ArrivalPrediction] = load("kingsCrossArrivals")
        public static let abbeyWoodDepartures: [ArrivalDeparture] = load("abbeyWoodDepartures")
        public static let busStopArrivals: [BusArrival] = load("busStopArrivals")
        public static let disruptedStations: [DisruptedPoint] = load("disruptedStations")
        public static let journeyResults: JourneyResults = load("journeyResultsKingsXToWaterlooNow")

        // Resources are flattened into one bundle, so the prefix keeps these apart from the unit tests' files.
        private static func load<D: Decodable>(_ name: String) -> D {
            decodedValue(for: loadJSON(named: "Screenshots-\(name)"))
        }
    }
}
