import Foundation
import Testing

@testable import Models

struct BusStopTests {

    @Test
    func stopsSharingAStopAreaAreOnePlace() {
        let stops = [
            placeStop("A", name: "Holloway Road", area: "490G1", metresNorth: 0),
            placeStop("B", name: "Holloway Road / Nag's Head", area: "490G1", metresNorth: 30)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map { $0.stops.map(\.stop.id) } == [["A", "B"]])
    }

    @Test
    func stopsWithTheSameNameAndNoStopAreaAreOnePlace() {
        let stops = [
            placeStop("A", name: "King's Cross Station", area: nil, metresNorth: 0),
            placeStop("B", name: "King's Cross Station", area: nil, metresNorth: 40)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map { $0.stops.map(\.stop.id) } == [["A", "B"]])
    }

    @Test
    func stopsInTheSameStopAreaFarApartAreSeparatePlaces() {
        let stops = [
            placeStop("A", name: "Longland Drive", area: "490G1", metresNorth: 0),
            placeStop("B", name: "Longland Drive", area: "490G1", metresNorth: 300)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map { $0.stops.map(\.stop.id) } == [["A"], ["B"]])
    }

    @Test
    func unrelatedStopsCloseTogetherAreSeparatePlaces() {
        let stops = [
            placeStop("A", name: "Swinton Street", area: "490G1", metresNorth: 0),
            placeStop("B", name: "Acton Street", area: "490G2", metresNorth: 20)
        ]

        let places = stops.groupedByPlace()

        #expect(places.count == 2)
    }

    @Test
    func placesKeepTheOrderOfTheirStopsAndAreNamedAfterTheFirst() {
        let stops = [
            placeStop("far", name: "Far Road", area: nil, metresNorth: 500),
            placeStop("corner", name: "Near Road / Corner", area: "490G1", metresNorth: 120),
            placeStop("near", name: "Near Road", area: "490G1", metresNorth: 100)
        ]

        let places = stops.groupedByPlace()

        #expect(places.map(\.id) == ["far", "corner"])
        #expect(places.map(\.name) == ["Far Road", "Near Road / Corner"])
        #expect(places.map(\.distance) == [500, 120])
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
            makeBusStop("north", name: "North Road", metresNorth: 450),
            makeBusStop("south", name: "South Road", metresNorth: -450),
            makeBusStop("east", name: "East Road", metresEast: 450),
            makeBusStop("west", name: "West Road", metresEast: -450),
            makeBusStop("too far east", name: "Far Road", metresEast: 600)
        ])

        let places = database.nearbyPlaces(to: testOrigin, within: 500, limit: 20)

        #expect(Set(places.map(\.id)) == ["north", "south", "east", "west"])
    }

    @Test
    func nearbyPlacesAreThoseWhoseNearestStopIsWithinTheRadius() {
        let database = BusStopDatabase(stops: [
            makeBusStop("outside", name: "Far Road", metresNorth: 510),
            makeBusStop("inside", name: "Near Road", metresNorth: 490)
        ])

        let places = database.nearbyPlaces(to: testOrigin, within: 500, limit: 20)

        #expect(places.map(\.id) == ["inside"])
    }

    @Test
    func nearbyPlacesKeepTheirStopsBeyondTheRadius() {
        let database = BusStopDatabase(stops: [
            makeBusStop("near side", name: "Edge Road", metresNorth: 450),
            makeBusStop("far side", name: "Edge Road", metresNorth: 550)
        ])

        let places = database.nearbyPlaces(to: testOrigin, within: 500, limit: 20)

        #expect(places.map { $0.stops.map(\.stop.id) } == [["near side", "far side"]])
    }

    @Test
    func nearbyPlacesAreTheNearestUpToTheLimit() {
        let database = BusStopDatabase(stops: [
            makeBusStop("third", name: "Third Road", metresNorth: 300),
            makeBusStop("first", name: "First Road", metresNorth: 100),
            makeBusStop("second", name: "Second Road", metresNorth: 200)
        ])

        let places = database.nearbyPlaces(to: testOrigin, within: 500, limit: 2)

        #expect(places.map(\.id) == ["first", "second"])
    }

    @Test
    func stopsByIDFollowTheIDsOrderAndSkipUnknownIDs() {
        let database = BusStopDatabase(stops: [
            makeBusStop("A", metresNorth: 0),
            makeBusStop("B", metresNorth: 10),
            makeBusStop("C", metresNorth: 20)
        ])

        #expect(database.stops(ids: ["C", "gone", "A"]).map(\.id) == ["C", "A"])
    }

    @Test
    func oppositeStopIsTheNearestStopRunningTheOtherWay() {
        let stops = [
            makeBusStop("G", name: "Barnet Church", area: "490G1", bearing: "SE"),
            makeBusStop("H", name: "Barnet Church", area: "490G1", metresNorth: -20, metresEast: 35, bearing: "SE"),
            makeBusStop("K", name: "Barnet Church", area: "490G2", metresEast: -10, bearing: "NW"),
            makeBusStop("L", name: "Barnet Church", area: "490G2", metresNorth: -20, metresEast: 20, bearing: "NW")
        ]
        let database = BusStopDatabase(stops: stops)

        let opposites = stops.map { database.oppositeStop(of: $0)?.id }

        #expect(opposites == ["K", "L", "G", "H"])
    }

    @Test(arguments: [
        ("S", true),
        ("SE", true),
        ("E", false),
        ("N", false),
        (nil, false)
    ])
    func oppositeStopRunsRoughlyTheOtherWay(otherBearing: String?, isOpposite: Bool) {
        let northbound = makeBusStop("north", bearing: "N")
        let database = BusStopDatabase(stops: [northbound, makeBusStop("other", metresEast: 20, bearing: otherBearing)])

        #expect((database.oppositeStop(of: northbound) != nil) == isOpposite)
    }

    @Test
    func aStopWithNoBearingHasNoOppositeStop() {
        let unknown = makeBusStop("unknown")
        let database = BusStopDatabase(stops: [unknown, makeBusStop("south", metresEast: 20, bearing: "S")])

        #expect(database.oppositeStop(of: unknown) == nil)
    }

    @Test
    func aStopBeyond150MetresIsNotOpposite() {
        let northbound = makeBusStop("north", bearing: "N")
        let database = BusStopDatabase(stops: [northbound, makeBusStop("south", metresEast: 160, bearing: "S")])

        #expect(database.oppositeStop(of: northbound) == nil)
    }

    @Test
    func oppositeStopMustPickThisStopBack() {
        let stops = [
            makeBusStop("A", bearing: "N"),
            makeBusStop("B", metresEast: 30, bearing: "S"),
            makeBusStop("C", metresEast: 40, bearing: "N")
        ]
        let database = BusStopDatabase(stops: stops)

        let opposites = stops.map { database.oppositeStop(of: $0)?.id }

        #expect(opposites == [nil, "C", "B"])
    }

    @Test
    func stopsInBoundsIncludeStopsOnTheEdge() {
        let database = BusStopDatabase(stops: [
            makeBusStop("centre", metresNorth: 0),
            makeBusStop("north edge", metresNorth: 100),
            makeBusStop("west edge", metresEast: -100)
        ])

        let stops = database.stops(in: bounds(metresAcross: 200), limit: 10)

        #expect(Set(stops.map(\.id)) == ["centre", "north edge", "west edge"])
    }

    @Test
    func stopsInBoundsExcludeStopsBeyondEitherAxis() {
        let database = BusStopDatabase(stops: [
            makeBusStop("inside", metresNorth: 50, metresEast: 50),
            makeBusStop("too far north", metresNorth: 150),
            makeBusStop("too far east", metresEast: 150)
        ])

        let stops = database.stops(in: bounds(metresAcross: 200), limit: 10)

        #expect(stops.map(\.id) == ["inside"])
    }

    @Test
    func stopsInBoundsAreNearestTheCentreUpToTheLimit() {
        let database = BusStopDatabase(stops: [
            makeBusStop("edge", metresNorth: 90),
            makeBusStop("middle", metresEast: -50),
            makeBusStop("centre", metresNorth: 10)
        ])

        let stops = database.stops(in: bounds(metresAcross: 200), limit: 2)

        #expect(stops.map(\.id) == ["centre", "middle"])
    }

    @Test
    func stopsInEmptyBoundsAreNone() {
        let database = BusStopDatabase(stops: [makeBusStop("far", metresNorth: 1_000)])

        #expect(database.stops(in: bounds(metresAcross: 200), limit: 10).isEmpty)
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
    func boundsShorterSideIsTheShorterOfWidthAndHeight() {
        let tall = LocationBounds(center: testOrigin, latitudeDelta: 2_000 / 111_195, longitudeDelta: longitudeDelta(metres: 500))

        #expect(abs(tall.shorterSide - 500) < 10)
    }

    @Test
    func expandedBoundsGrowEachSideAtBothEnds() {
        let expanded = bounds(metresAcross: 200).expanded(by: 0.25)

        #expect(abs(expanded.shorterSide - 300) < 1)
        #expect(abs(expanded.center.lat - testOrigin.lat) < 1e-9)
        #expect(abs(expanded.center.lon - testOrigin.lon) < 1e-9)
    }

    // MARK: - Helpers

    private func bounds(metresAcross metres: Double) -> LocationBounds {
        LocationBounds(center: testOrigin, latitudeDelta: metres / 111_195, longitudeDelta: longitudeDelta(metres: metres))
    }

    private func longitudeDelta(metres: Double) -> Double {
        metres / (111_195 * cos(testOrigin.lat * .pi / 180))
    }

    private func placeStop(_ id: String, name: String, area: String?, metresNorth: Double) -> BusPlace.Stop {
        BusPlace.Stop(makeBusStop(id, name: name, area: area, metresNorth: metresNorth), distance: metresNorth)
    }
}
