import Foundation

public struct NearbyNationalRailStation: Hashable, Sendable {
    public let distance: Double
    public let stopPoint: StopPoint

    public init(
        _ stopPoint: StopPoint,
        distance: Double
    ) {
        self.stopPoint = stopPoint
        self.distance = distance
    }
}
