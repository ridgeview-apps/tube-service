import Models
import Testing
import CoreLocation

@testable import DataStores

@MainActor
struct LocationDataStoreTests {

    @Test
    func nearestStationsToPentonvilleLeavesOutFinchley() throws {
        // Given
        let pentonville = LocationCoordinate(lat: 51.531504, lon: -0.113384)

        // When
        let nearestStations = Self.stations.nearestStations(to: pentonville, within: 5000)

        // Then
        #expect(nearestStations.map(\.station.id) == ["940GZZLUAGL", "HUBKGX", "940GZZLURSQ"])
        #expect(nearestStations[0].distance.isApproximatelyEqual(to: 489.53, plusOrMinus: 0.1))
        #expect(nearestStations[1].distance.isApproximatelyEqual(to: 687.13, plusOrMinus: 0.1))
        #expect(nearestStations[2].distance.isApproximatelyEqual(to: 1205.0274, plusOrMinus: 0.1))
    }

    @Test
    func nearestStationsToNorthFinchley() throws {
        // Given
        let northFinchleyHighRoad = LocationCoordinate(lat: 51.618227, lon: -0.176675)

        // When
        let nearestStations = Self.stations.nearestStations(to: northFinchleyHighRoad, within: 5000)

        // Then
        #expect(nearestStations.prefix(4).map(\.station.id) == ["940GZZLUWOP", "940GZZLUWFN", "940GZZLUTAW", "940GZZLUFYC"])
        #expect(nearestStations[0].distance.isApproximatelyEqual(to: 606.16, plusOrMinus: 0.1))
        #expect(nearestStations[1].distance.isApproximatelyEqual(to: 1270.45, plusOrMinus: 0.1))
        #expect(nearestStations[2].distance.isApproximatelyEqual(to: 1387.44, plusOrMinus: 0.1))
        #expect(nearestStations[3].distance.isApproximatelyEqual(to: 2216.50, plusOrMinus: 0.1))
    }

    @Test
    func nearestStationsToParisIsEmpty() throws {
        // Given
        let paris = LocationCoordinate(lat: 48.856613, lon: 2.352222)

        // When
        let nearestStations = Self.stations.nearestStations(to: paris, within: 5000)

        // Then
        #expect(nearestStations.isEmpty)
    }

    @Test
    func requestLocationAccessRequestsAuthorizationAndAwaitsPermission() {
        // Given
        let (locationManager, model) = makeModel()

        // When
        model.requestLocationAccess()

        // Then
        let isAwaitingPermission = if case .awaitingPermission = model.currentLocationState { true } else { false }
        #expect(locationManager.requestWhenInUseAuthorizationCallCount == 1)
        #expect(isAwaitingPermission)
    }

    @Test
    func requestLocationAccessIfNotAskedOnlyRequestsWhenUndetermined() {
        // Given
        let undeterminedManager = StubLocationManager()
        undeterminedManager.authorizationStatus = .notDetermined
        let (_, undeterminedModel) = makeModel(locationManager: undeterminedManager)
        let deniedManager = StubLocationManager()
        deniedManager.authorizationStatus = .denied
        let (_, deniedModel) = makeModel(locationManager: deniedManager)

        // When
        undeterminedModel.requestLocationAccessIfNotAsked()
        deniedModel.requestLocationAccessIfNotAsked()

        // Then
        #expect(undeterminedManager.requestWhenInUseAuthorizationCallCount == 1)
        #expect(deniedManager.requestWhenInUseAuthorizationCallCount == 0)
    }

    @Test
    func refreshCurrentLocationDoesNothingWhenUnauthorized() {
        // Given
        let locationManager = StubLocationManager()
        locationManager.authorizationStatus = .denied
        let (_, model) = makeModel(locationManager: locationManager)

        // When
        model.refreshCurrentLocation()

        // Then
        #expect(locationManager.requestLocationCallCount == 0)
    }

    @Test
    func refreshIfStaleSkipsTheRequestWhenTheLocationIsUnderAMinuteOld() {
        // Given
        var currentTime = Date(timeIntervalSince1970: 0)
        let locationManager = StubLocationManager()
        locationManager.locationsToReturnOnRequest = [CLLocation(latitude: 51.531504, longitude: -0.113384)]
        let (_, model) = makeModel(locationManager: locationManager, now: { currentTime })
        model.refreshCurrentLocationIfStale()

        // When
        currentTime += 59
        model.refreshCurrentLocationIfStale()

        // Then
        #expect(locationManager.requestLocationCallCount == 1)
    }

    @Test
    func refreshIfStaleRequestsAgainOnceTheLocationIsOverAMinuteOld() {
        // Given
        var currentTime = Date(timeIntervalSince1970: 0)
        let locationManager = StubLocationManager()
        locationManager.locationsToReturnOnRequest = [CLLocation(latitude: 51.531504, longitude: -0.113384)]
        let (_, model) = makeModel(locationManager: locationManager, now: { currentTime })
        model.refreshCurrentLocationIfStale()

        // When
        currentTime += 61
        model.refreshCurrentLocationIfStale()

        // Then
        #expect(locationManager.requestLocationCallCount == 2)
    }

    @Test
    func refreshIfStaleRequestsAgainAfterAFailedRequest() {
        // Given
        let locationManager = StubLocationManager()
        let (_, model) = makeModel(locationManager: locationManager)
        model.refreshCurrentLocationIfStale()
        locationManager.simulateLocationFailure(TestError.expected)

        // When
        model.refreshCurrentLocationIfStale()

        // Then
        #expect(locationManager.requestLocationCallCount == 2)
    }

    @Test
    func currentLocationIsPendingUntilItArrives() {
        // Given
        let locationManager = StubLocationManager()
        let (_, model) = makeModel(locationManager: locationManager)
        model.refreshCurrentLocation()
        let isPendingBeforeUpdate = model.isCurrentLocationPending

        // When
        locationManager.simulateLocationUpdate([CLLocation(latitude: 51.531504, longitude: -0.113384)])

        // Then
        #expect(isPendingBeforeUpdate)
        #expect(!model.isCurrentLocationPending)
    }

    @Test
    func currentLocationIsNoLongerPendingWhenItFails() {
        // Given
        let locationManager = StubLocationManager()
        let (_, model) = makeModel(locationManager: locationManager)
        model.refreshCurrentLocation()

        // When
        locationManager.simulateLocationFailure(TestError.expected)

        // Then
        #expect(!model.isCurrentLocationPending)
    }

    @Test
    func currentLocationIsPendingWhileThePermissionPromptShows() {
        // Given
        let locationManager = StubLocationManager()
        locationManager.authorizationStatus = .notDetermined
        let (_, model) = makeModel(locationManager: locationManager)
        let isPendingBeforePrompt = model.isCurrentLocationPending

        // When
        model.requestLocationAccess()

        // Then
        #expect(!isPendingBeforePrompt)
        #expect(model.isCurrentLocationPending)
    }

    @Test
    func currentLocationIsNoLongerPendingWhenPermissionIsDenied() {
        // Given
        let locationManager = StubLocationManager()
        locationManager.authorizationStatus = .notDetermined
        let (_, model) = makeModel(locationManager: locationManager)
        model.requestLocationAccess()

        // When
        locationManager.simulateAuthorizationChange(.denied)

        // Then
        #expect(!model.isCurrentLocationPending)
    }

    @Test
    func currentLocationIsNotPendingWhenUnauthorized() {
        // Given
        let locationManager = StubLocationManager()
        locationManager.authorizationStatus = .denied

        // When
        let (_, model) = makeModel(locationManager: locationManager)

        // Then
        #expect(!model.isCurrentLocationPending)
    }

    @Test
    func freshNameOnlyAppliesToTheNextLocation() async {
        // Given
        let locationManager = StubLocationManager()
        let geocoder = StubReverseGeocoder()
        let (_, model) = makeModel(locationManager: locationManager, geocoder: geocoder)
        locationManager.locationsToReturnOnRequest = [CLLocation(latitude: 51.531504, longitude: -0.113384)]
        model.refreshCurrentLocation()
        await model.locationNameUpdateTask?.value

        locationManager.locationsToReturnOnRequest = [CLLocation(latitude: 51.531600, longitude: -0.113384)]
        model.refreshCurrentLocationWithFreshName()
        await model.locationNameUpdateTask?.value

        // When
        locationManager.locationsToReturnOnRequest = [CLLocation(latitude: 51.531700, longitude: -0.113384)]
        model.refreshCurrentLocation()
        await model.locationNameUpdateTask?.value

        // Then
        #expect(geocoder.callCount == 2)
    }

    @Test
    func freshNameSurvivesAPlainRefreshBeforeTheLocationArrives() async {
        // Given
        let locationManager = StubLocationManager()
        let geocoder = StubReverseGeocoder()
        let (_, model) = makeModel(locationManager: locationManager, geocoder: geocoder)
        locationManager.locationsToReturnOnRequest = [CLLocation(latitude: 51.531504, longitude: -0.113384)]
        model.refreshCurrentLocation()
        await model.locationNameUpdateTask?.value

        locationManager.locationsToReturnOnRequest = nil
        model.refreshCurrentLocationWithFreshName()
        model.refreshCurrentLocation()

        // When
        locationManager.simulateLocationUpdate([CLLocation(latitude: 51.531600, longitude: -0.113384)])
        await model.locationNameUpdateTask?.value

        // Then
        #expect(geocoder.callCount == 2)
    }

    // Given in no particular order, so the tests prove the sorting
    private static let stations = [
        makeStation("940GZZLUFYC", lat: 51.600921, lon: -0.192527),
        makeStation("940GZZLURSQ", lat: 51.523073, lon: -0.124285),
        makeStation("940GZZLUWOP", lat: 51.618014, lon: -0.18542),
        makeStation("HUBKGX", lat: 51.530663, lon: -0.123194),
        makeStation("940GZZLUTAW", lat: 51.630597, lon: -0.17921),
        makeStation("940GZZLUAGL", lat: 51.53184, lon: -0.10635),
        makeStation("940GZZLUWFN", lat: 51.609426, lon: -0.188362)
    ]

    private static func makeStation(_ id: String, lat: Double, lon: Double) -> Station {
        Station(id: id, icsCode: "1000000", name: id, location: LocationCoordinate(lat: lat, lon: lon), lineGroups: [])
    }

    private func makeModel(
        locationManager: StubLocationManager = StubLocationManager(),
        geocoder: ReverseGeocoderType = StubReverseGeocoder(),
        now: @escaping () -> Date = { .now }
    ) -> (StubLocationManager, LocationDataStore) {
        let tflAPI = StubTflAPIClient()
        let stations = StationsDataStore.stub(tflAPI: tflAPI)
        let model = LocationDataStore(locationManager: locationManager, stations: stations, geocoder: geocoder, now: now)
        return (locationManager, model)
    }
}

private enum TestError: Error {
    case expected
}

private final class StubReverseGeocoder: ReverseGeocoderType, @unchecked Sendable {
    private(set) var callCount = 0
    private(set) var cancellationCount = 0
    private let delayNanoseconds: UInt64

    init(delayNanoseconds: UInt64 = 0) {
        self.delayNanoseconds = delayNanoseconds
    }

    func locationName(for location: CLLocation) async throws -> LocationName? {
        callCount += 1

        do {
            if delayNanoseconds > 0 {
                try await Task.sleep(nanoseconds: delayNanoseconds)
            }
            return nil
        } catch is CancellationError {
            cancellationCount += 1
            throw CancellationError()
        }
    }
}
