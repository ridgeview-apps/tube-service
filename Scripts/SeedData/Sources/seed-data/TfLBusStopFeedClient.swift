import Foundation
import SeedDataCore

/// TfL's open data feed of bus stops, on tfl.gov.uk rather than its API, so no key.
struct TfLBusStopFeedClient {

    private let fetcher = RetryingFetcher()

    func fetchPositions() async throws -> [String: GridPosition] {
        let data = try await fetcher.data(from: URL(string: "https://tfl.gov.uk/tfl/syndication/feeds/bus-stops.csv")!)
        return try TfLBusStopFeed.positions(csv: String(decoding: data, as: UTF8.self))
    }
}
