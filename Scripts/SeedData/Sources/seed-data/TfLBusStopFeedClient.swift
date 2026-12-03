import Foundation
import SeedDataCore

/// TfL's open data feed of bus stops, on tfl.gov.uk rather than its API, so no key.
struct TfLBusStopFeedClient {

    private let fetcher = RetryingFetcher()
    // Send a browser's user agent (not URLSession's): tfl.gov.uk's Cloudflare returns 403 to GitHub's runners otherwise.
    private let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"

    func fetchPositions() async throws -> [String: GridPosition] {
        let url = URL(string: "https://tfl.gov.uk/tfl/syndication/feeds/bus-stops.csv")!
        let data = try await fetcher.data(from: url, userAgent: userAgent)
        return try TfLBusStopFeed.positions(csv: String(decoding: data, as: UTF8.self))
    }
}
