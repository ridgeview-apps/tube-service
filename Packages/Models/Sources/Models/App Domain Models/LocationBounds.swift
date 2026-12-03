import Foundation

/// A rectangle of latitude and longitude, such as the area a map shows.
public struct LocationBounds: Hashable, Sendable {
    public let southWest: LocationCoordinate
    public let northEast: LocationCoordinate

    public init(southWest: LocationCoordinate, northEast: LocationCoordinate) {
        self.southWest = southWest
        self.northEast = northEast
    }

    public init(center: LocationCoordinate, latitudeDelta: Double, longitudeDelta: Double) {
        self.init(
            southWest: LocationCoordinate(lat: center.lat - latitudeDelta / 2, lon: center.lon - longitudeDelta / 2),
            northEast: LocationCoordinate(lat: center.lat + latitudeDelta / 2, lon: center.lon + longitudeDelta / 2)
        )
    }

    public var center: LocationCoordinate {
        LocationCoordinate(lat: (southWest.lat + northEast.lat) / 2, lon: (southWest.lon + northEast.lon) / 2)
    }

    /// The length of the shorter side in metres, measured through the centre.
    public var shorterSide: Double {
        let height = LocationCoordinate(lat: southWest.lat, lon: center.lon)
            .distance(to: LocationCoordinate(lat: northEast.lat, lon: center.lon))
        let width = LocationCoordinate(lat: center.lat, lon: southWest.lon)
            .distance(to: LocationCoordinate(lat: center.lat, lon: northEast.lon))
        return min(height, width)
    }

    public func contains(_ coordinate: LocationCoordinate) -> Bool {
        (southWest.lat...northEast.lat).contains(coordinate.lat) && (southWest.lon...northEast.lon).contains(coordinate.lon)
    }

    /// The same centre, with each side grown by `fraction` of its length at both ends.
    public func expanded(by fraction: Double) -> LocationBounds {
        let scale = 1 + (2 * fraction)
        return LocationBounds(
            center: center,
            latitudeDelta: (northEast.lat - southWest.lat) * scale,
            longitudeDelta: (northEast.lon - southWest.lon) * scale
        )
    }
}
