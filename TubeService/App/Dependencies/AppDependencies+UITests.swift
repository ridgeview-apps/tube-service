import CoreLocation
import DataStores
import Foundation
import Models
import Shared

#if DEBUG

    extension AppDependencies {

        /// Stubbed dependencies for a UI test launch, starting from the saved state the test asked for.
        static func uiTests(_ configuration: TubeUITestLaunchConfiguration) -> AppDependencies {
            let scenario = configuration.scenario
            let now = configuration.now

            let userDefaults = UserDefaults.emptiedUITestSuite(named: "UITests")
            scenario.savedState.write(to: userDefaults, now: now)
            userDefaults.featureFlags = FeatureFlags(
                isStatusHistoryEnabled: scenario.enablesUnreleasedFeatures,
                isNotificationsEnabled: scenario.enablesUnreleasedFeatures,
                isPaywallBypassed: scenario.hasTubeServicePlus
            )

            let locationManager = StubLocationManager()
            locationManager.locationsToReturnOnRequest = [
                CLLocation(latitude: 51.530823, longitude: -0.123821)  // King's Cross
            ]

            let tflAPI: TflAPIClientType =
                switch scenario.fixtures {
                case .screenshots: ScreenshotTflAPIClient()
                case .functional: StubTflAPIClient()
                }

            return AppDependencies(
                tflAPI: tflAPI,
                tubeServiceAPI: StubTubeServiceAPIClient(),
                notificationsAPI: StubNotificationsAPIClient(),
                systemStatusAPI: StubSystemStatusAPIClient(),
                locationManager: locationManager,
                reverseGeocoder: StubReverseGeocoder(),
                makeLocalSearchCompleterClient: { StubLocalSearchCompleterClient() },
                userDefaults: UserDefaultsProvider(userDefaults),
                pushNotificationEnvironment: .stub,
                purchaseProductIDs: .stub,
                // Plus comes from the debug paywall bypass, which only applies outside App Store installs.
                readInstallEnvironment: { .xcode },
                clock: .fixed(at: now)
            )
        }
    }

    extension UITestScenario.SavedState {

        func write(to userDefaults: UserDefaults, now: Date) {
            switch self {
            case .freshInstall:
                break
            case .returningUser:
                userDefaults.userPreferences = UserPreferences(
                    favouriteStops: [
                        .station(id: "HUBABW"),  // Abbey Wood
                        .station(id: "HUBKGX"),  // King's Cross & St Pancras International
                        .busStop(id: "490000129R")  // King's Cross Station (R)
                    ],
                    favouriteLineIDs: [.elizabeth, .victoria],
                    journeyModePreset: .trainAndBus,
                    recentlySavedJourneys: [
                        SavedJourney(
                            id: UUID(),
                            fromLocation: .station(id: "HUBKGX"),  // King's Cross & St Pancras International
                            toLocation: .station(id: "HUBWAT"),  // Waterloo
                            viaLocation: nil,
                            lastUsed: now.addingTimeInterval(-24 * 60 * 60)
                        )
                    ],
                    readSystemStatusMessage: nil
                )
                userDefaults.set(
                    NewFeatureBadges(firstSeenAt: [:], usedFeatures: [.buses]).rawValue,
                    forKey: UserDefaults.Keys.newFeatureBadges.rawValue
                )
            }
        }
    }

#endif
