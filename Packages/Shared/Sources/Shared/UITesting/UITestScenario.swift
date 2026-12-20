import Foundation

public typealias TubeUITestLaunchConfiguration = UITestLaunchConfiguration<UITestScenario>

public struct UITestScenario: Codable, Sendable {

    public enum Fixtures: String, Codable, Sendable {
        case screenshots
        case functional
    }

    public enum SavedState: String, Codable, Sendable {
        /// Nothing saved: no favourites, recent journeys or notification setup.
        case freshInstall
        /// Favourites and a recent journey.
        case returningUser
    }

    public var fixtures: Fixtures
    public var savedState: SavedState
    /// Subscribed to Tube Service Plus (through the debug paywall bypass).
    public var hasTubeServicePlus: Bool
    /// Turns on the features still behind debug flags.
    public var enablesUnreleasedFeatures: Bool

    public init(
        fixtures: Fixtures,
        savedState: SavedState,
        hasTubeServicePlus: Bool = false,
        enablesUnreleasedFeatures: Bool = false
    ) {
        self.fixtures = fixtures
        self.savedState = savedState
        self.hasTubeServicePlus = hasTubeServicePlus
        self.enablesUnreleasedFeatures = enablesUnreleasedFeatures
    }
}

public extension UITestScenario.Fixtures {
    /// The time the fixtures' dates were written around. Launch with this as `now` so their times look current.
    /// `fastlane/Snapfile` sets the simulator's status bar to the same time.
    var now: Date {
        switch self {
        case .screenshots, .functional:
            Date(timeIntervalSince1970: 1_781_253_660)  // Friday 12 June 2026, 09:41 in London (Apple's 9:41)
        }
    }
}
