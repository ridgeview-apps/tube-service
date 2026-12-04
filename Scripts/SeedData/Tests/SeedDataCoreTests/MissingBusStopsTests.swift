import Foundation
import Testing

@testable import SeedDataCore

struct MissingBusStopsTests {

    private func stop(_ id: String, name: String = "King's Cross Station", missingSince: String? = nil) throws -> LondonBusStop {
        LondonBusStop(
            id: id,
            name: name,
            locality: "King's Cross",
            letter: "D",
            towards: "Farringdon",
            stopCode: "54174",
            stopAreaID: nil,
            lat: 51.53,
            lon: -0.12,
            bearing: "S",
            isHailAndRide: false,
            routes: ["46", "63"],
            missingSince: try missingSince.map { try date($0) }
        )
    }

    private func date(_ text: String) throws -> Date {
        try Date(text, strategy: LondonBusStop.missingSinceFormat)
    }

    private let today = Date(timeIntervalSince1970: 1_796_400_000)  // 2026-12-04 16:00 UTC

    @Test
    func keepsAStopTfLNoLongerListsFromToday() throws {
        let result = MissingBusStops.merge(listed: [], current: [try stop("490000129D")], today: today)

        #expect(result.stops == [try stop("490000129D", missingSince: "2026-12-04")])
        #expect(result.keptCount == 1)
    }

    @Test
    func keepsTheDayAStopFirstWentMissing() throws {
        let missingStop = try stop("490000129D", missingSince: "2026-03-01")

        let result = MissingBusStops.merge(listed: [], current: [missingStop], today: today)

        #expect(result.stops == [missingStop])
    }

    @Test
    func takesTfLsDataForAStopListedAgain() throws {
        let listedStop = try stop("490000129D", name: "King's Cross")

        let result = MissingBusStops.merge(
            listed: [listedStop],
            current: [try stop("490000129D", missingSince: "2026-03-01")],
            today: today
        )

        #expect(result.stops == [listedStop])
        #expect(result.keptCount == 0)
    }

    @Test
    func removesAStopMissingForOver12Months() throws {
        let result = MissingBusStops.merge(
            listed: [],
            current: [try stop("490000129D", missingSince: "2025-12-03"), try stop("490000129E", missingSince: "2025-12-04")],
            today: today
        )

        #expect(result.stops.map(\.id) == ["490000129E"])
        #expect(result.expiredCount == 1)
    }

    @Test
    func sortsListedAndKeptStopsByID() throws {
        let result = MissingBusStops.merge(
            listed: [try stop("490000129C"), try stop("490000129E")],
            current: [try stop("490000129D")],
            today: today
        )

        #expect(result.stops.map(\.id) == ["490000129C", "490000129D", "490000129E"])
    }
}
