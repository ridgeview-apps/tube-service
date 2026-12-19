import Foundation

public extension FloatingPoint {

    // Swift Testing has no equivalent of `XCTAssertEqual(_:_:accuracy:)`.
    func isApproximatelyEqual(to other: Self, plusOrMinus tolerance: Self) -> Bool {
        precondition(tolerance >= 0, "Tolerance must be non-negative")
        return abs(self - other) <= tolerance
    }
}
