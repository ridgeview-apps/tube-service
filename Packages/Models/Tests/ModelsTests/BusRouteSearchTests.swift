import Foundation
import Testing

@testable import Models

struct BusRouteSearchTests {

    @Test(arguments: [("N73", "N73"), ("n73", "N73"), (" 73 ", "73"), ("sl6", "SL6")])
    func routesMatchIgnoringCaseAsDisplayed(text: String, route: String) {
        let database = BusStopDatabase(stops: [
            makeBusStop("A", routes: ["73", "N73"]),
            makeBusStop("B", routes: ["SL6"], metresNorth: 1_000)
        ])

        #expect(database.route(matching: text) == route)
    }

    @Test(arguments: ["7", "N", "730", "N73 angel", "", "   "])
    func onlyWholeRoutesMatch(text: String) {
        let database = BusStopDatabase(stops: [makeBusStop("A", routes: ["73", "N73"])])

        #expect(database.route(matching: text) == nil)
    }

    @Test
    func placesOnARouteHaveEveryStopOnItAndNoOthers() {
        let database = BusStopDatabase(stops: [
            makeBusStop("angel", name: "Angel Station", routes: ["38", "73"]),
            makeBusStop("essex", name: "Essex Road Station", routes: ["73"], metresNorth: 1_000),
            makeBusStop("highbury", name: "Highbury Corner", routes: ["271"], metresNorth: 2_000),
            makeBusStop("night", name: "Oxford Circus", routes: ["N73"], metresNorth: 3_000)
        ])

        let places = database.places(onRoute: "73", near: nil)

        #expect(Set(places.flatMap { $0.stops.map(\.stop.id) }) == ["angel", "essex"])
    }

    @Test
    func withALocationNearestPlacesComeFirst() {
        let database = BusStopDatabase(stops: [
            makeBusStop("far", name: "Angel Station", routes: ["73"], metresNorth: 3_000),
            makeBusStop("near", name: "Stoke Newington", routes: ["73"], metresNorth: 500),
            makeBusStop("middle", name: "Essex Road Station", routes: ["73"], metresNorth: -1_000)
        ])

        let places = database.places(onRoute: "73", near: testOrigin)

        #expect(places.map(\.id) == ["near", "middle", "far"])
        #expect(places.allSatisfy { $0.distance != nil })
    }

    @Test
    func withoutALocationPlacesAreAToZ() {
        let database = BusStopDatabase(stops: [
            makeBusStop("stoke", name: "Stoke Newington", routes: ["73"], metresNorth: 0),
            makeBusStop("essex islington", name: "Essex Road Station", locality: "Islington", routes: ["73"], metresNorth: 1_000),
            makeBusStop("angel", name: "Angel Station", routes: ["73"], metresNorth: 2_000),
            makeBusStop("essex canonbury", name: "Essex Road Station", locality: "Canonbury", routes: ["73"], metresNorth: 3_000)
        ])

        let places = database.places(onRoute: "73", near: nil)

        #expect(places.map(\.id) == ["angel", "essex canonbury", "essex islington", "stoke"])
        #expect(places.allSatisfy { $0.distance == nil })
    }

    @Test
    func stopsAtOnePlaceAreOnePlace() {
        let database = BusStopDatabase(stops: [
            makeBusStop("northbound", name: "Angel Station", routes: ["73"], metresNorth: 0),
            makeBusStop("southbound", name: "Angel Station", routes: ["73"], metresNorth: 30)
        ])

        let places = database.places(onRoute: "73", near: testOrigin)

        #expect(places.map { $0.stops.map(\.stop.id) } == [["northbound", "southbound"]])
    }

    @Test
    func everyBundledRouteFindsEveryStopOnIt() throws {
        let stopIDsByRoute = Dictionary(
            grouping: try BusStopDatabase.london.allStops().flatMap { stop in stop.routes.map { ($0, stop.id) } },
            by: \.0
        )
        .mapValues { Set($0.map(\.1)) }

        let mismatched = stopIDsByRoute.filter { route, stopIDs in
            let places = BusStopDatabase.london.places(onRoute: route, near: nil)
            return BusStopDatabase.london.route(matching: route) != route
                || Set(places.flatMap { $0.stops.map(\.stop.id) }) != stopIDs
        }

        #expect(!stopIDsByRoute.isEmpty)
        #expect(mismatched.keys.sorted() == [])
    }
}
