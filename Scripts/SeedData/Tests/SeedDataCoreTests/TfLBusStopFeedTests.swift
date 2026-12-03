import Testing

@testable import SeedDataCore

struct TfLBusStopFeedTests {

    @Test
    func readsEachStopsGridPositionByNaptanID() throws {
        let csv = [
            "Stop_Code_LBSL,Bus_Stop_Code,Naptan_Atco,Stop_Name,Location_Easting,Location_Northing,Heading,Stop_Area,Virtual_Bus_Stop",
            "19174,73977,490009313W,Longland Drive,525862,193999,290,TK10,0",
            "HC852,95586,490002256Y,\"Hail & Ride Greenway, Totteridge\",525829,193763,12,ZU54,1",
            "BP123,,,No NaPTAN ID,525000,193000,0,ZZ01,0",
            "BP124,12345,490000000X,No position,,,0,ZZ01,0",
            ""
        ]
        .joined(separator: "\r\n")

        let positions = try TfLBusStopFeed.positions(csv: csv)

        #expect(
            positions == [
                "490009313W": GridPosition(easting: 525862, northing: 193999),
                "490002256Y": GridPosition(easting: 525829, northing: 193763)
            ]
        )
    }

    @Test
    func failsWhenAColumnIsMissing() {
        #expect(throws: TfLBusStopFeed.MissingColumns.self) {
            try TfLBusStopFeed.positions(csv: "Naptan_Atco,Location_Easting\n490009313W,525862\n")
        }
    }
}
