import Foundation
import Testing

@testable import Models

struct BusStopTests {

    private let origin = LocationCoordinate(lat: 51.5, lon: -0.1)

    @Test
    func stopsSharingAStopAreaAreOnePlace() {
        let stops = [
            nearbyStop("A", name: "Holloway Road", area: "490G1", metresNorth: 0),
            nearbyStop("B", name: "Holloway Road / Nag's Head", area: "490G1", metresNorth: 30)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map { $0.stops.map(\.stop.id) } == [["A", "B"]])
    }

    @Test
    func stopsWithTheSameNameAndNoStopAreaAreOnePlace() {
        let stops = [
            nearbyStop("A", name: "King's Cross Station", area: nil, metresNorth: 0),
            nearbyStop("B", name: "King's Cross Station", area: nil, metresNorth: 40)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map { $0.stops.map(\.stop.id) } == [["A", "B"]])
    }

    @Test
    func stopsInTheSameStopAreaFarApartAreSeparatePlaces() {
        let stops = [
            nearbyStop("A", name: "Longland Drive", area: "490G1", metresNorth: 0),
            nearbyStop("B", name: "Longland Drive", area: "490G1", metresNorth: 300)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map { $0.stops.map(\.stop.id) } == [["A"], ["B"]])
    }

    @Test
    func unrelatedStopsCloseTogetherAreSeparatePlaces() {
        let stops = [
            nearbyStop("A", name: "Swinton Street", area: "490G1", metresNorth: 0),
            nearbyStop("B", name: "Acton Street", area: "490G2", metresNorth: 20)
        ]

        let places = stops.groupedByPlace()

        #expect(places.count == 2)
    }

    @Test
    func placesAreNamedAfterAndOrderedByTheirNearestStop() {
        let stops = [
            nearbyStop("far", name: "Far Road", area: nil, metresNorth: 500),
            nearbyStop("near", name: "Near Road / Corner", area: "490G1", metresNorth: 120),
            nearbyStop("nearest", name: "Near Road", area: "490G1", metresNorth: 100)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map(\.name) == ["Near Road", "Far Road"])
        #expect(places.map(\.id) == ["nearest", "far"])
        #expect(places.first?.distance == 100)
    }

    @Test
    func everyBundledStopReads() throws {
        let stops = try BusStopDatabase.london.allStops()

        #expect(!stops.isEmpty)
    }

    @Test
    func databaseKeepsEveryFieldOfAStop() {
        let full = BusStop(
            id: "490000129D",
            name: "King's Cross Station",
            locality: "Kings Cross",
            letter: "155",
            towards: "Farringdon or Holborn Circus",
            stopCode: "54174",
            stopAreaID: "490G00129D",
            location: LocationCoordinate(lat: 51.53045, lon: -0.12328),
            bearing: "SE",
            isHailAndRide: true,
            routes: ["46", "63", "N63"]
        )
        let sparse = BusStop(
            id: "03700074",
            name: "Langley Road",
            locality: nil,
            letter: nil,
            towards: nil,
            stopCode: nil,
            stopAreaID: nil,
            location: LocationCoordinate(lat: 51.504967, lon: -0.573346),
            bearing: nil,
            isHailAndRide: false,
            routes: []
        )
        let database = BusStopDatabase(stops: [full, sparse])

        #expect(database.stops(ids: [full.id, sparse.id]) == [full, sparse])
    }

    @Test
    func nearbyPlacesIncludeStopsInEveryDirection() {
        let database = BusStopDatabase(stops: [
            stop("north", name: "North Road", metresNorth: 450),
            stop("south", name: "South Road", metresNorth: -450),
            stop("east", name: "East Road", metresEast: 450),
            stop("west", name: "West Road", metresEast: -450),
            stop("too far east", name: "Far Road", metresEast: 600)
        ])

        let places = database.nearbyPlaces(to: origin, within: 500, limit: 20)

        #expect(Set(places.map(\.id)) == ["north", "south", "east", "west"])
    }

    @Test
    func nearbyPlacesAreThoseWhoseNearestStopIsWithinTheRadius() {
        let database = BusStopDatabase(stops: [
            stop("outside", name: "Far Road", metresNorth: 510),
            stop("inside", name: "Near Road", metresNorth: 490)
        ])

        let places = database.nearbyPlaces(to: origin, within: 500, limit: 20)

        #expect(places.map(\.id) == ["inside"])
    }

    @Test
    func nearbyPlacesKeepTheirStopsBeyondTheRadius() {
        let database = BusStopDatabase(stops: [
            stop("near side", name: "Edge Road", metresNorth: 450),
            stop("far side", name: "Edge Road", metresNorth: 550)
        ])

        let places = database.nearbyPlaces(to: origin, within: 500, limit: 20)

        #expect(places.map { $0.stops.map(\.stop.id) } == [["near side", "far side"]])
    }

    @Test
    func nearbyPlacesAreTheNearestUpToTheLimit() {
        let database = BusStopDatabase(stops: [
            stop("third", name: "Third Road", metresNorth: 300),
            stop("first", name: "First Road", metresNorth: 100),
            stop("second", name: "Second Road", metresNorth: 200)
        ])

        let places = database.nearbyPlaces(to: origin, within: 500, limit: 2)

        #expect(places.map(\.id) == ["first", "second"])
    }

    @Test
    func stopsByIDFollowTheIDsOrderAndSkipUnknownIDs() {
        let database = BusStopDatabase(stops: [
            stop("A", metresNorth: 0),
            stop("B", metresNorth: 10),
            stop("C", metresNorth: 20)
        ])

        #expect(database.stops(ids: ["C", "gone", "A"]).map(\.id) == ["C", "A"])
    }

    @Test
    func oppositeStopIsTheOtherStopAtAPlaceOfTwo() {
        let northbound = stop("north", name: "Holloway Road", metresNorth: 0)
        let southbound = stop("south", name: "Holloway Road", metresNorth: 30)
        let database = BusStopDatabase(stops: [northbound, southbound, stop("other", name: "Other", metresNorth: 10)])

        #expect(database.oppositeStop(of: northbound)?.id == "south")
        #expect(database.oppositeStop(of: southbound)?.id == "north")
    }

    @Test
    func aStopAloneHasNoOppositeStop() {
        let lone = stop("lone", name: "Swan Lane", metresNorth: 0)
        let database = BusStopDatabase(stops: [lone, stop("other", name: "Other", metresNorth: 20)])

        #expect(database.oppositeStop(of: lone) == nil)
    }

    @Test
    func aPlaceOfMoreThanTwoStopsHasNoOppositeStop() {
        let first = stop("A", name: "King's Cross Station", metresNorth: 0)
        let database = BusStopDatabase(stops: [
            first,
            stop("B", name: "King's Cross Station", metresNorth: 20),
            stop("C", name: "King's Cross Station", metresNorth: 40)
        ])

        #expect(database.oppositeStop(of: first) == nil)
    }

    @Test
    func stopsInBoundsIncludeStopsOnTheEdge() {
        let database = BusStopDatabase(stops: [
            stop("centre", metresNorth: 0),
            stop("north edge", metresNorth: 100),
            stop("west edge", metresEast: -100)
        ])

        let stops = database.stops(in: bounds(metresAcross: 200), limit: 10)

        #expect(Set(stops.map(\.id)) == ["centre", "north edge", "west edge"])
    }

    @Test
    func stopsInBoundsExcludeStopsBeyondEitherAxis() {
        let database = BusStopDatabase(stops: [
            stop("inside", metresNorth: 50, metresEast: 50),
            stop("too far north", metresNorth: 150),
            stop("too far east", metresEast: 150)
        ])

        let stops = database.stops(in: bounds(metresAcross: 200), limit: 10)

        #expect(stops.map(\.id) == ["inside"])
    }

    @Test
    func stopsInBoundsAreNearestTheCentreUpToTheLimit() {
        let database = BusStopDatabase(stops: [
            stop("edge", metresNorth: 90),
            stop("middle", metresEast: -50),
            stop("centre", metresNorth: 10)
        ])

        let stops = database.stops(in: bounds(metresAcross: 200), limit: 2)

        #expect(stops.map(\.id) == ["centre", "middle"])
    }

    @Test
    func stopsInEmptyBoundsAreNone() {
        let database = BusStopDatabase(stops: [stop("far", metresNorth: 1_000)])

        #expect(database.stops(in: bounds(metresAcross: 200), limit: 10).isEmpty)
    }

    @Test
    func boundsLongerSideIsTheLongerOfWidthAndHeight() {
        let tall = LocationBounds(center: origin, latitudeDelta: 2_000 / 111_195, longitudeDelta: longitudeDelta(metres: 500))

        #expect(abs(tall.longerSide - 2_000) < 10)
    }

    @Test
    func expandedBoundsGrowEachSideAtBothEnds() {
        let expanded = bounds(metresAcross: 200).expanded(by: 0.25)

        #expect(abs(expanded.longerSide - 300) < 1)
        #expect(abs(expanded.center.lat - origin.lat) < 1e-9)
        #expect(abs(expanded.center.lon - origin.lon) < 1e-9)
    }

    // MARK: - Helpers

    private func bounds(metresAcross metres: Double) -> LocationBounds {
        LocationBounds(center: origin, latitudeDelta: metres / 111_195, longitudeDelta: longitudeDelta(metres: metres))
    }

    private func longitudeDelta(metres: Double) -> Double {
        metres / (111_195 * cos(origin.lat * .pi / 180))
    }

    private func nearbyStop(_ id: String, name: String, area: String?, metresNorth: Double) -> NearbyBusStop {
        NearbyBusStop(stop(id, name: name, area: area, metresNorth: metresNorth), distance: metresNorth)
    }

    private func stop(
        _ id: String,
        name: String = "Stop",
        area: String? = nil,
        metresNorth: Double = 0,
        metresEast: Double = 0
    ) -> BusStop {
        BusStop(
            id: id,
            name: name,
            locality: nil,
            letter: nil,
            towards: nil,
            stopCode: nil,
            stopAreaID: area,
            location: LocationCoordinate(
                lat: origin.lat + metresNorth / 111_195,
                lon: origin.lon + metresEast / (111_195 * cos(origin.lat * .pi / 180))
            ),
            bearing: nil,
            isHailAndRide: false,
            routes: []
        )
    }
}
