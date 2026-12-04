import CoreLocation
import Foundation
import MapKit
import Models
import Shared

public protocol ReverseGeocoderType: Sendable {
    func locationName(for location: CLLocation) async throws -> LocationName?
}

public struct MapKitReverseGeocoder: ReverseGeocoderType {

    public init() {}

    public func locationName(for location: CLLocation) async throws -> LocationName? {
        guard #available(iOS 26, *) else {
            let placemark = try await CLGeocoder().reverseGeocodeLocation(location).first
            return placemark.map { LocationName(name: $0.name, cityName: $0.locality) }
        }
        guard let request = MKReverseGeocodingRequest(location: location) else {
            return nil
        }
        return try await request.mapItems.first.map {
            LocationName(name: $0.name, cityName: $0.addressRepresentations?.cityName)
        }
    }
}

@Observable
@MainActor
public final class LocationDataStore: NSObject {

    public enum CurrentLocationState {
        case idle
        case awaitingPermission
        case locating
        case failed(Error)
    }

    // MARK: - State

    private let locationManager: LocationManagerType
    private let locationManagerDelegate = LocationManagerDelegate()
    private let stations: StationsDataStore
    private let geocoder: ReverseGeocoderType
    private let now: () -> Date

    public private(set) var authorizationStatus: CLAuthorizationStatus
    public private(set) var currentLocationState: CurrentLocationState = .idle
    public private(set) var nearestStations: [NearbyStation] = []

    private var currentLocation: Timestamped<LocationCoordinate>?
    private var locationName: Timestamped<LocationName>?
    private var needsFreshLocationName = false
    private(set) var locationNameUpdateTask: Task<Void, Never>?

    private static let maxLocationAge: TimeInterval = 60
    private static let minLocationNameRefreshInterval: TimeInterval = 60
    private static let minLocationNameRefreshDistance: Double = 500
    // Wide enough for outer London, where stations can be a few km apart
    public static let maxNearbyStationDistance: Double = 10_000

    public init(
        locationManager: LocationManagerType,
        stations: StationsDataStore,
        geocoder: ReverseGeocoderType = MapKitReverseGeocoder(),
        now: @escaping () -> Date = { .now }
    ) {
        self.locationManager = locationManager
        self.authorizationStatus = locationManager.authorizationStatus
        self.stations = stations
        self.geocoder = geocoder
        self.now = now
        super.init()

        locationManagerDelegate.onAction = { [weak self] action in
            self?.handleLocationManagerDelegateAction(action)
        }
        locationManager.setDelegate(locationManagerDelegate)
    }

    // MARK: - Outputs

    public var currentLocationCoordinate: LocationCoordinate? {
        currentLocation?.value
    }

    public var currentLocationName: LocationName? {
        locationName?.value
    }

    public var isAuthorized: Bool {
        locationManager.isAuthorized
    }

    public var isCurrentLocationPending: Bool {
        guard currentLocation == nil else { return false }
        switch currentLocationState {
        case .awaitingPermission, .locating: return true
        // Allowed access requests the location straight away, so this is only the moment before it does
        case .idle: return isAuthorized
        case .failed: return false
        }
    }

    public var isAuthorizedOrUndetermined: Bool {
        locationManager.isAuthorized || authorizationStatus == .notDetermined
    }

    // MARK: - Actions

    public func requestLocationAccess() {
        currentLocationState = .awaitingPermission
        locationManager.requestWhenInUseAuthorization()
    }

    public func requestLocationAccessIfNotAsked() {
        guard authorizationStatus == .notDetermined else { return }
        requestLocationAccess()
    }

    public func refreshCurrentLocationIfStale() {
        if let currentLocation, !currentLocation.isOlder(than: Self.maxLocationAge, at: now()) {
            return
        }
        refreshCurrentLocation()
    }

    public func refreshCurrentLocation() {
        guard isAuthorized else {
            return
        }
        currentLocationState = .locating
        locationManager.requestLocation()
    }

    public func refreshCurrentLocationWithFreshName() {
        guard isAuthorized else {
            return
        }
        needsFreshLocationName = true
        refreshCurrentLocation()
    }

    // MARK: - Implementation

    private func handleLocationManagerDelegateAction(_ action: LocationManagerDelegate.Action) {
        switch action {
        case .didChangeAuthorization:
            authorizationStatus = locationManager.authorizationStatus
            if isAuthorized {
                refreshCurrentLocationIfStale()
            } else {
                resetLocationState()
            }
        case .didFailWithError(_, let error):
            currentLocationState = .failed(error)
        case .didUpdateLocations(_, let locations):
            guard let location = locations.last?.toLocation() else {
                return
            }
            currentLocationState = .idle
            processLocationUpdate(location)
        }
    }

    private func processLocationUpdate(_ newCoordinate: LocationCoordinate) {
        let oldCoordinate = currentLocationCoordinate
        currentLocation = Timestamped(value: newCoordinate, date: now())
        if shouldRefreshLocationName(from: oldCoordinate, to: newCoordinate) {
            refreshLocationName(for: newCoordinate)
        }
        needsFreshLocationName = false
        nearestStations = stations.allLondon.nearestStations(to: newCoordinate, within: Self.maxNearbyStationDistance)
    }

    private func shouldRefreshLocationName(
        from oldCoordinate: LocationCoordinate?,
        to newCoordinate: LocationCoordinate
    ) -> Bool {
        guard !needsFreshLocationName, let oldCoordinate else {
            return true
        }
        let hasMovedFarEnough = newCoordinate.distance(to: oldCoordinate) > Self.minLocationNameRefreshDistance
        let isNameOldEnough = locationName?.isOlder(than: Self.minLocationNameRefreshInterval, at: now()) ?? true
        return hasMovedFarEnough && isNameOldEnough
    }

    private func refreshLocationName(for coordinate: LocationCoordinate) {
        locationNameUpdateTask?.cancel()
        locationNameUpdateTask = Task { [weak self] in
            guard let self else { return }
            do {
                guard let name = try await geocoder.locationName(for: coordinate.toCLLocation()),
                    currentLocationCoordinate == coordinate
                else {
                    return
                }
                locationName = Timestamped(value: name, date: now())
            } catch {
                if Task.isCancelled {
                    return
                }
                AppLogger.networking.error("Failed to update location name for new location: \(error)")
            }
        }
    }

    private func resetLocationState() {
        locationNameUpdateTask?.cancel()
        locationNameUpdateTask = nil
        currentLocation = nil
        locationName = nil
        needsFreshLocationName = false
        currentLocationState = .idle
        nearestStations = []
    }
}

private struct Timestamped<Value> {
    let value: Value
    let date: Date

    func isOlder(than age: TimeInterval, at now: Date) -> Bool {
        now.timeIntervalSince(date) > age
    }
}

extension Sequence where Element == Station {
    public func nearestStations(to location: LocationCoordinate, within radius: Double) -> [NearbyStation] {
        map { station in
            NearbyStation(station, distance: location.distance(to: station.location))
        }.filter {
            $0.distance <= radius
        }.sorted {
            $0.distance < $1.distance
        }
    }
}

private extension LocationName {
    init(name: String?, cityName: String?) {
        let titleItems = [name, cityName].compactMap { $0 }.filter { !$0.isEmpty }

        let titleItem: String = titleItems.indices.contains(0) ? titleItems[0] : ""
        let subtitleItem: String = titleItems.indices.contains(1) ? titleItems[1] : ""

        self.init(
            title: titleItem,
            subtitle: subtitleItem
        )
    }
}


private class LocationManagerDelegate: NSObject, CLLocationManagerDelegate {
    enum Action {
        case didChangeAuthorization(LocationManagerType)
        case didFailWithError(LocationManagerType, Error)
        case didUpdateLocations(LocationManagerType, [CLLocation])
    }

    var onAction: ((Action) -> Void)?

    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onAction?(.didChangeAuthorization(manager))
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        onAction?(.didFailWithError(manager, error))
    }

    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        onAction?(.didUpdateLocations(manager, locations))
    }
}
