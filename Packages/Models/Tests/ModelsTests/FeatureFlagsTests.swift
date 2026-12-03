import Foundation
import Testing

@testable import Models

struct FeatureFlagsTests {

    @Test
    func decodingOlderStoredValueTurnsNewFlagsOff() throws {
        let decoded = try #require(FeatureFlags(rawValue: #"{"isStatusHistoryEnabled":true}"#))

        #expect(decoded.isStatusHistoryEnabled)
        #expect(!decoded.isNotificationsEnabled)
    }

    @Test
    func decodingStoredValueIgnoresRemovedFlags() throws {
        let decoded = try #require(
            FeatureFlags(rawValue: #"{"isNotificationsEnabled":true,"isBusesEnabled":true}"#)
        )

        #expect(decoded.isNotificationsEnabled)
    }

    @Test
    func roundTripsThroughRawValue() throws {
        let flags = FeatureFlags(isNotificationsEnabled: true)

        let decoded = try #require(FeatureFlags(rawValue: flags.rawValue))

        #expect(decoded.isNotificationsEnabled)
        #expect(!decoded.isStatusHistoryEnabled)
    }
}
