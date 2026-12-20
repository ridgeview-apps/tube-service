import Foundation

/// A value rather than a `() -> Date` closure so SwiftUI can compare it when it's in the environment. Closures can't be
/// compared, so every environment update would re-evaluate the views that read one.
public struct AppClock: Sendable {

    private let fixedDate: Date?

    public static let live = AppClock(fixedDate: nil)

    public static func fixed(at date: Date) -> AppClock {
        AppClock(fixedDate: date)
    }

    public var now: Date {
        fixedDate ?? .now
    }
}
