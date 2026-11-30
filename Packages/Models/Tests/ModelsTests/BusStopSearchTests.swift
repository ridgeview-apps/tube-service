import Foundation
import Testing

@testable import Models

struct BusStopSearchTests {

    @Test
    func wordsMatchTheStartOfWordsInAnyOrder() {
        let database = BusStopDatabase(stops: [
            makeBusStop("holloway", name: "Holloway Road"),
            makeBusStop("camden", name: "Camden Road", metresNorth: 1_000)
        ])

        #expect(database.searchPlaces(matching: "road hollo", near: nil, limit: 30).map(\.id) == ["holloway"])
    }

    @Test(arguments: ["kings cross", "king's cross", "king’s cross"])
    func apostrophesAreIgnored(query: String) {
        let database = BusStopDatabase(stops: [
            makeBusStop("station", name: "King's Cross Station"),
            makeBusStop("road", name: "Kings Cross Road", metresNorth: 1_000)
        ])

        let places = database.searchPlaces(matching: query, near: nil, limit: 30)

        #expect(Set(places.map(\.id)) == ["station", "road"])
    }

    @Test
    func areaIsSearchedAfterTheName() {
        let database = BusStopDatabase(stops: [
            makeBusStop("liverpool", name: "Liverpool Road", locality: "Holloway Road", metresNorth: 100),
            makeBusStop("holloway", name: "Holloway Road", locality: "Islington", metresNorth: 900),
            makeBusStop("elsewhere", name: "Liverpool Road", locality: "Islington", metresNorth: 2_000)
        ])

        let places = database.searchPlaces(matching: "holloway road", near: testOrigin, limit: 30)

        #expect(places.map(\.id) == ["holloway", "liverpool"])
    }

    @Test(arguments: ["high barnet", "high barn"])
    func namesWithTheWordsTogetherComeBeforeNearerNamesWithThemApart(query: String) {
        let database = BusStopDatabase(stops: [
            makeBusStop("whetstone", name: "Whetstone High Road / Friern Barnet Lane", metresNorth: 300),
            makeBusStop("station", name: "High Barnet Station", metresNorth: 2_300),
            makeBusStop("high street", name: "Barnet High Street", metresNorth: 2_800),
            makeBusStop("union", name: "Union Street", locality: "High Barnet", metresNorth: 3_000)
        ])

        let places = database.searchPlaces(matching: query, near: testOrigin, limit: 30)

        #expect(places.map(\.id) == ["station", "whetstone", "high street", "union"])
    }

    @Test
    func withALocationNearestComeFirst() {
        let database = BusStopDatabase(stops: [
            makeBusStop("far", name: "Abbey Road", locality: "St Johns Wood", metresNorth: 3_000),
            makeBusStop("near", name: "Abbey Road", locality: "West Ham", metresNorth: 500),
            makeBusStop("middle", name: "Abbey Road", locality: "Barking", metresNorth: -1_000)
        ])

        let places = database.searchPlaces(matching: "abbey road", near: testOrigin, limit: 30)

        #expect(places.map(\.id) == ["near", "middle", "far"])
        #expect(places.map(\.distance).allSatisfy { $0 != nil })
    }

    @Test
    func withoutALocationNamesStartingWithTheQueryComeFirstThenAToZ() {
        let database = BusStopDatabase(stops: [
            makeBusStop("abbey", name: "Abbey Road Station", metresNorth: 0),
            makeBusStop("cowley", name: "Station Road", locality: "Cowley", metresNorth: 1_000),
            makeBusStop("high street", name: "Station Road / High Street", metresNorth: 2_000),
            makeBusStop("barnet", name: "Station Road", locality: "Barnet", metresNorth: 3_000)
        ])

        let places = database.searchPlaces(matching: "station road", near: nil, limit: 30)

        #expect(places.map(\.id) == ["barnet", "cowley", "high street", "abbey"])
        #expect(places.allSatisfy { $0.distance == nil })
    }

    @Test
    func stopsAtOnePlaceAreOnePlace() {
        let database = BusStopDatabase(stops: [
            makeBusStop("northbound", name: "Holloway Road", metresNorth: 0),
            makeBusStop("southbound", name: "Holloway Road", metresNorth: 30)
        ])

        let places = database.searchPlaces(matching: "holloway", near: testOrigin, limit: 30)

        #expect(places.map { $0.stops.map(\.stop.id) } == [["northbound", "southbound"]])
    }

    @Test
    func placesStopAtTheLimit() {
        let database = BusStopDatabase(stops: [
            makeBusStop("first", name: "Park Road", locality: "Barnet", metresNorth: 0),
            makeBusStop("second", name: "Park Road", locality: "Cowley", metresNorth: 1_000),
            makeBusStop("third", name: "Park Road", locality: "Ealing", metresNorth: 2_000)
        ])

        #expect(database.searchPlaces(matching: "park", near: testOrigin, limit: 2).map(\.id) == ["first", "second"])
    }

    @Test(arguments: ["\"holloway", "holloway*", "^holloway -road", "(holloway)", "holloway:"])
    func searchSyntaxIsIgnored(query: String) {
        let database = BusStopDatabase(stops: [
            makeBusStop("holloway", name: "Holloway Road"),
            makeBusStop("camden", name: "Camden Road", metresNorth: 1_000)
        ])

        #expect(database.searchPlaces(matching: query, near: nil, limit: 30).map(\.id) == ["holloway"])
    }

    @Test(arguments: ["AND", "OR", "NOT", "NEAR(", "holloway OR camden"])
    func searchOperatorsAreWordsToMatch(query: String) {
        let database = BusStopDatabase(stops: [
            makeBusStop("holloway", name: "Holloway Road"),
            makeBusStop("camden", name: "Camden Road", metresNorth: 1_000)
        ])

        #expect(database.searchPlaces(matching: query, near: nil, limit: 30).isEmpty)
    }

    @Test(arguments: ["", "   ", "'", "&", "\"", "*", "-", "("])
    func queriesWithoutWordsFindNothing(query: String) {
        let database = BusStopDatabase(stops: [makeBusStop("A", name: "Elephant & Castle")])

        #expect(database.searchPlaces(matching: query, near: nil, limit: 30).isEmpty)
    }

    @Test
    func stopsByCodeIncludeEveryStopSharingIt() {
        let database = BusStopDatabase(stops: [
            makeBusStop("A", stopCode: "54174"),
            makeBusStop("B", stopCode: "54174", metresNorth: 5_000),
            makeBusStop("C", stopCode: "54175")
        ])

        #expect(database.stops(code: "54174").map(\.id) == ["A", "B"])
        #expect(database.stops(code: "99999").isEmpty)
    }

    @Test(arguments: [("54174", "54174"), (" 54174 ", "54174"), ("5417", nil), ("541745", nil), ("5417a", nil), ("５４１７４", nil)])
    func stopCodesAreExactlyFiveDigits(text: String, code: String?) {
        #expect(BusStop.stopCode(in: text) == code)
    }

    @Test
    func everyBundledStopNameFindsItsStop() throws {
        let stopsByName = Dictionary(try BusStopDatabase.london.allStops().map { ($0.name, $0) }) { first, _ in first }

        let missing = stopsByName.values.filter { stop in
            let nearest = BusStopDatabase.london.searchPlaces(matching: stop.name, near: stop.location, limit: 1).first
            return nearest?.stops.contains { $0.stop.id == stop.id } != true
        }

        #expect(!stopsByName.isEmpty)
        #expect(missing.map(\.name) == [])
    }
}
