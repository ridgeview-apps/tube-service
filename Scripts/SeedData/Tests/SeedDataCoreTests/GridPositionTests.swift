import Testing

@testable import SeedDataCore

struct GridPositionTests {

    @Test
    func movingByAGridOffsetLandsWhereNaptanPutsTheOtherStop() {
        let lowerSloaneStreet = GridPosition(easting: 528024, northing: 178578)
        let sloaneSquare = GridPosition(easting: 527925, northing: 178686)

        let moved = GridOffset.moving(lat: 51.49166, lon: -0.15732, from: lowerSloaneStreet, to: sloaneSquare)

        #expect(abs(moved.lat - 51.49266) <= 0.00002)
        #expect(abs(moved.lon - -0.15871) <= 0.00002)
    }

    @Test
    func movingByNoOffsetKeepsTheLocation() {
        let position = GridPosition(easting: 525849, northing: 193970)

        let moved = GridOffset.moving(lat: 51.63048, lon: -0.18313, from: position, to: position)

        #expect(moved == (51.63048, -0.18313))
    }

    @Test
    func distanceIsInMetres() {
        #expect(GridPosition(easting: 0, northing: 0).distance(to: GridPosition(easting: 30, northing: 40)) == 50)
    }
}
