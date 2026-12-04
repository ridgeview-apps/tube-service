import Foundation
import Models
import Testing

@testable import DataStores

@MainActor
struct StationsDataStoreTests {

    private let kingsCross = Station(
        id: "HUBKGX",
        icsCode: "1000129",
        name: "King's Cross & St Pancras International",
        location: LocationCoordinate(lat: 51.530663, lon: -0.123194),
        lineGroups: [
            .init(atcoCode: "940GZZLUKSX", lineIds: [.circle, .hammersmithAndCity, .metropolitan]),
            .init(atcoCode: "940GZZLUKSX", lineIds: [.victoria])
        ]
    )
    private let paddington = Station(
        id: "HUBPAD",
        icsCode: "1000174",
        name: "Paddington",
        location: LocationCoordinate(lat: 51.516581, lon: -0.175689),
        lineGroups: [
            .init(atcoCode: "940GZZLUPAC", lineIds: [.bakerloo]),
            .init(atcoCode: "910GPADTON", lineIds: [.elizabeth])
        ]
    )
    private let angel = Station(
        id: "940GZZLUAGL",
        icsCode: "1000007",
        name: "Angel",
        location: LocationCoordinate(lat: 51.53184, lon: -0.10635),
        lineGroups: [.init(atcoCode: "940GZZLUAGL", lineIds: [.northern])]
    )

    // MARK: - Nearest National Rail stations

    @Test
    func nearestNationalRailStationsLeavesOutLondonStations() throws {
        // Given
        let nationalRailJSON = """
            [
                { "commonName": "Essex Road", "icsCode": "1001103", "lat": 51.540705, "lon": -0.096276 },
                { "commonName": "London King's Cross", "icsCode": "1001171", "lat": 51.530883, "lon": -0.122926 },
                { "commonName": "Angel", "icsCode": "1000007", "lat": 51.5345, "lon": -0.1060 },
                { "commonName": "Caledonian Road & Barnsbury", "icsCode": "1001043", "lat": 51.543041, "lon": -0.116729 },
                { "commonName": "Manchester Piccadilly", "icsCode": "90004938", "lat": 53.477361, "lon": -2.23091 }
            ]
            """
        let nationalRailStations = try JSONDecoder().decode([StopPoint].self, from: Data(nationalRailJSON.utf8))
        let stations = StationsDataStore(
            tflAPI: StubTflAPIClient(),
            stations: [kingsCross, paddington, angel],
            nationalRailStations: nationalRailStations
        )
        let pentonville = LocationCoordinate(lat: 51.531504, lon: -0.113384)

        // When
        let nearest = stations.nearestNationalRailStations(to: pentonville, within: 10_000)

        // Then
        #expect(nearest.map(\.stopPoint.commonName) == ["Caledonian Road & Barnsbury", "Essex Road"])
    }

    // MARK: - Stations

    @Test
    func loadStationsByID() {
        let stations = makeStore()

        #expect(stations.station(forID: "HUBKGX") == kingsCross)
        #expect(stations.station(forID: "HUBPAD") == paddington)
        #expect(stations.station(forID: "940GZZLUAGL") == angel)
        #expect(stations.station(forID: "NOT-A-STATION") == nil)
    }

    @Test(
        arguments: [
            "King's Cross & St Pancras International",
            "Kings Cross St Pancras International",
            "Kin",
            "ternational",
            "kings cross",
            "kings cross st pancras",
            "  kings cross  "
        ]
    )
    func filteredStationsByPartialName(partialName: String) {
        let stations = makeStore()

        #expect(stations.filteredStations(matchingName: partialName) == [kingsCross])
    }

    @Test
    func filteredStationsStopAtTheLimit() {
        let stations = makeStore()

        #expect(stations.filteredStations(matchingName: "n", limit: 2) == [kingsCross, paddington])
    }

    @Test
    func stationsInBoundsLeaveOutThoseBeyondAnyEdge() {
        let stations = makeStore()
        let aroundKingsCross = LocationBounds(
            southWest: LocationCoordinate(lat: 51.52, lon: -0.15),
            northEast: LocationCoordinate(lat: 51.54, lon: -0.11)
        )

        #expect(stations.stations(in: aroundKingsCross) == [kingsCross])
    }

    // MARK: - Notices

    @Test
    func stationNoticesListLiveOnesFirst() async throws {
        let stations = try makeStore(
            disruptedPointsJSON: """
                [
                    { "atcoCode": "940GZZLUKSX", "description": "Mini ramps are available.", "appearance": "Information" },
                    { "atcoCode": "940GZZLUKSX", "description": "The lifts are closed from Monday.", "appearance": "PlannedWork" },
                    { "atcoCode": "940GZZLUKSX", "description": "The station is closed.", "appearance": "RealTime" }
                ]
                """
        )

        await stations.refreshStationDisruptions()

        #expect(
            stations.notices(forStationID: "HUBKGX")?.map(\.text) == [
                "The station is closed.",
                "The lifts are closed from Monday.",
                "Mini ramps are available."
            ]
        )
    }

    @Test
    func closureNoticesComeFirst() async throws {
        let stations = try makeStore(
            disruptedPointsJSON: """
                [
                    { "atcoCode": "940GZZLUKSX", "description": "Lifts are out of service.", "appearance": "RealTime", "type": "Information" },
                    { "atcoCode": "940GZZLUKSX", "description": "Westbound trains will not stop.", "appearance": "PlannedWork", "type": "Part Closure" }
                ]
                """
        )

        await stations.refreshStationDisruptions()

        #expect(stations.notices(forStationID: "HUBKGX")?.map(\.text) == ["Westbound trains will not stop.", "Lifts are out of service."])
        #expect(stations.notices(forStationID: "HUBKGX")?.first?.isClosure == true)
    }

    @Test
    func noticesAreGroupedByTheStationOfEachStop() async throws {
        let stations = try makeStore(
            disruptedPointsJSON: """
                [
                    { "atcoCode": "940GZZLUPAC", "description": "Bakerloo line: mini ramps are available." },
                    { "atcoCode": "910GPADTON", "description": "Elizabeth line: lifts are out of service." },
                    { "atcoCode": "940GZZLUKSX", "description": "Lifts are out of service." },
                    { "atcoCode": "940GZZLUNOT", "description": "A stop at no known station." }
                ]
                """
        )

        await stations.refreshStationDisruptions()

        #expect(
            stations.notices(forStationID: "HUBPAD")?.map(\.text) == [
                "Bakerloo line: mini ramps are available.", "Elizabeth line: lifts are out of service."
            ]
        )
        #expect(stations.notices(forStationID: "HUBKGX")?.map(\.text) == ["Lifts are out of service."])
        #expect(stations.notices(forStationID: "940GZZLUAGL") == [])
    }

    @Test
    func endedNoticesAreLeftOut() async throws {
        let twoPM = try Date("2026-11-12T14:00:00Z", strategy: .iso8601)
        let stations = try makeStore(
            disruptedPointsJSON: """
                [
                    { "atcoCode": "940GZZLUKSX", "description": "Exit only after the event.", "toDate": "2026-11-12T12:40:00Z" },
                    { "atcoCode": "940GZZLUKSX", "description": "Lifts are out of service.", "toDate": "2026-11-30T00:00:00Z" }
                ]
                """,
            now: twoPM
        )

        await stations.refreshStationDisruptions()

        #expect(stations.notices(forStationID: "HUBKGX")?.map(\.text) == ["Lifts are out of service."])
    }

    @Test
    func noticesLoadUntilTheFirstFetchSucceeds() async throws {
        let stations = try makeStore(
            disruptedPointsJSON: """
                [{ "atcoCode": "940GZZLUKSX", "description": "Lifts are out of service." }]
                """
        )
        #expect(stations.isLoadingNotices)
        #expect(stations.notices(forStationID: "HUBKGX") == nil)

        await stations.refreshStationDisruptions()

        #expect(!stations.isLoadingNotices)
        #expect(stations.notices(forStationID: "HUBKGX")?.map(\.text) == ["Lifts are out of service."])
    }

    @Test
    func noticesStopLoadingWhenTheFirstFetchFails() async {
        let tflAPI = StubTflAPIClient()
        tflAPI.fetchStationDisruptionsError = URLError(.notConnectedToInternet)
        let stations = StationsDataStore(tflAPI: tflAPI, stations: [kingsCross], now: { .now })

        await stations.refreshStationDisruptions()

        #expect(!stations.isLoadingNotices)
        #expect(stations.notices(forStationID: "HUBKGX") == nil)
    }
}

// MARK: - Private helpers

private extension StationsDataStoreTests {

    func makeStore(disruptedPointsJSON: String, now: Date = .now) throws -> StationsDataStore {
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedDisruptedPoints = .success200(
            try JSONDecoder.tflModelDecoder.decode([DisruptedPoint].self, from: Data(disruptedPointsJSON.utf8))
        )
        return StationsDataStore(tflAPI: tflAPI, stations: [kingsCross, paddington, angel], now: { now })
    }

    func makeStore() -> StationsDataStore {
        StationsDataStore(tflAPI: StubTflAPIClient(), stations: [kingsCross, paddington, angel])
    }
}
