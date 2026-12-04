import Foundation
@preconcurrency import MapKit
import Models
import Observation

public enum LocalSearchError: Error {
    case coordinateNotFound
}

@MainActor
@Observable
public final class LocalSearchResultsStore {

    public static let london = MKCoordinateRegion(
        center: .init(
            latitude: 51.5007282,
            longitude: -0.1246263
        ),
        span: .init(
            latitudeDelta: 50000,
            longitudeDelta: 50000
        )
    )

    public static let greaterLondon = MKCoordinateRegion(
        center: .init(latitude: 51.5072, longitude: -0.1276),
        span: .init(latitudeDelta: 0.45, longitudeDelta: 0.9)
    )

    // MARK: - State

    private let completerClient: LocalSearchCompleterClientType
    private let searchCompleterDelegate = LocalSearchCompleterDelegate()
    private let searchRegion: MKCoordinateRegion
    private let limitsResultsToRegion: Bool

    public private(set) var results: [LocationName] = []
    public private(set) var lastErrorMessage: String?
    /// The query that `results` answer, or `nil` while the latest query is still loading.
    public private(set) var completedQuery: String?

    public init(
        completerClient: LocalSearchCompleterClientType = MKLocalSearchCompleter(),
        searchRegion: MKCoordinateRegion? = nil,
        limitsResultsToRegion: Bool = false
    ) {
        self.completerClient = completerClient
        self.searchRegion = searchRegion ?? Self.london
        self.limitsResultsToRegion = limitsResultsToRegion
        completerClient.resultTypes = [.pointOfInterest, .address]
        if limitsResultsToRegion {
            completerClient.region = self.searchRegion
            completerClient.regionPriority = .required
        }

        searchCompleterDelegate.onAction = { [weak self] action in
            self?.handleLocalSearchCompleterDelegateAction(action)
        }
        completerClient.setDelegate(searchCompleterDelegate)
    }

    // MARK: - Actions

    public func searchForPlaces(matching searchTerm: String) {
        completedQuery = nil
        completerClient.cancel()
        completerClient.queryFragment = searchTerm
    }

    public func locationCoordinate(for searchResult: LocationName) async throws -> LocationCoordinate {
        let request: MKLocalSearch.Request

        request = MKLocalSearch.Request()
        request.naturalLanguageQuery = [searchResult.title, searchResult.subtitle].joined(separator: " ")
        request.region = searchRegion
        if limitsResultsToRegion {
            request.regionPriority = .required
        }

        let search = MKLocalSearch(request: request)

        let response = try await search.start()
        guard let mapItem = response.mapItems.first else {
            throw LocalSearchError.coordinateNotFound
        }

        let coordinate =
            if #available(iOS 26, *) {
                mapItem.location.coordinate
            } else {
                mapItem.placemark.coordinate
            }
        return LocationCoordinate(lat: coordinate.latitude, lon: coordinate.longitude)
    }

    // MARK: - Implementation

    private func handleLocalSearchCompleterDelegateAction(_ action: LocalSearchCompleterDelegate.Action) {
        switch action {
        case .didUpdateResults:
            lastErrorMessage = nil
            results = completerClient.searchResults.removingDuplicates()
            completedQuery = completerClient.queryFragment
        case .didFailWithError(let error):
            lastErrorMessage = error.localizedDescription
            results = []
            completedQuery = completerClient.queryFragment
        }
    }
}

private class LocalSearchCompleterDelegate: NSObject, MKLocalSearchCompleterDelegate {
    enum Action {
        case didUpdateResults
        case didFailWithError(Error)
    }

    var onAction: ((Action) -> Void)?

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        _ = completer
        onAction?(.didUpdateResults)
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        onAction?(.didFailWithError(error))
    }
}
