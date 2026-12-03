import Foundation

/// A point on the Ordnance Survey National Grid, in metres east and north.
public struct GridPosition: Equatable, Sendable {
    public let easting: Double
    public let northing: Double

    public init(easting: Double, northing: Double) {
        self.easting = easting
        self.northing = northing
    }

    public func distance(to other: GridPosition) -> Double {
        hypot(other.easting - easting, other.northing - northing)
    }
}

/// Moves a stop by the gap between two grid positions for it, e.g. NaPTAN's and TfL's bus stop feed's.
enum GridOffset {

    private static let metresPerDegreeOfLatitude = 6_371_008.8 * .pi / 180

    /// `lat` and `lon` moved by `to` minus `from`, rounded to 5 decimal places like TfL's.
    ///
    /// Use the offset from a position already known in both systems (not a full OSGB36 → WGS84 conversion): the datum
    /// shift between them cancels out.
    static func moving(lat: Double, lon: Double, from: GridPosition, to: GridPosition) -> (lat: Double, lon: Double) {
        let eastward = to.easting - from.easting
        let northward = to.northing - from.northing
        // Grid north is (lon + 2°) × sin(lat) off true north: the grid's central meridian is 2° W.
        let convergence = (lon + 2) * sin(lat * .pi / 180) * .pi / 180
        let east = eastward * cos(convergence) + northward * sin(convergence)
        let north = northward * cos(convergence) - eastward * sin(convergence)
        let movedLat = lat + north / metresPerDegreeOfLatitude
        let movedLon = lon + east / (metresPerDegreeOfLatitude * cos(lat * .pi / 180))
        return (rounded(movedLat), rounded(movedLon))
    }

    private static func rounded(_ degrees: Double) -> Double {
        (degrees * 100_000).rounded() / 100_000
    }
}
