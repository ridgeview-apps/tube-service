import Foundation

public struct LocationCoordinate: Codable, Hashable, Sendable {
    public let lat: Double
    public let lon: Double

    public init(lat: Double, lon: Double) {
        self.lat = lat
        self.lon = lon
    }

    public static let centralLondon = LocationCoordinate(lat: 51.5080, lon: -0.1281)
}

extension LocationCoordinate: Identifiable {
    public var id: Double { lat + lon }
}

public struct LocationName: Codable, Hashable, Identifiable, Sendable {
    public var id: Self { self }

    public let title: String
    public let subtitle: String

    public init(title: String, subtitle: String) {
        self.title = title
        self.subtitle = subtitle
    }
}
