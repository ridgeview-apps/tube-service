import Foundation

@testable import Models

let testOrigin = LocationCoordinate(lat: 51.5, lon: -0.1)

func makeBusStop(
    _ id: String,
    name: String = "Stop",
    locality: String? = nil,
    area: String? = nil,
    stopCode: String? = nil,
    routes: [String] = [],
    metresNorth: Double = 0,
    metresEast: Double = 0,
    bearing: String? = nil
) -> BusStop {
    BusStop(
        id: id,
        name: name,
        locality: locality,
        letter: nil,
        towards: nil,
        stopCode: stopCode,
        stopAreaID: area,
        location: LocationCoordinate(
            lat: testOrigin.lat + metresNorth / 111_195,
            lon: testOrigin.lon + metresEast / (111_195 * cos(testOrigin.lat * .pi / 180))
        ),
        bearing: bearing,
        isHailAndRide: false,
        routes: routes
    )
}
