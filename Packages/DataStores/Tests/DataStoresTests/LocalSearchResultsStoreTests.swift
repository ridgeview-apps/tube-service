import Foundation
@preconcurrency import MapKit
import Models
import Testing

@testable import DataStores

@MainActor
struct LocalSearchResultsStoreTests {

    @Test
    func searchForPlacesKeepsPreviousResultsAndForwardsQuery() {
        // Given
        let completerClient = StubLocalSearchCompleterClient()
        let model = LocalSearchResultsStore(completerClient: completerClient)
        completerClient.searchResults = [.init(title: "King's Cross", subtitle: "London")]
        completerClient.simulateDidUpdateResults()

        // When
        model.searchForPlaces(matching: "waterloo")

        // Then
        #expect(model.results == [.init(title: "King's Cross", subtitle: "London")])
        #expect(completerClient.cancelCallCount == 1)
        #expect(completerClient.queryFragment == "waterloo")
    }

    @Test
    func didUpdateResultsPublishesDeduplicatedValuesAndClearsError() {
        // Given
        let completerClient = StubLocalSearchCompleterClient()
        let model = LocalSearchResultsStore(completerClient: completerClient)

        completerClient.simulateDidFailWithError(TestError.expected)
        #expect(model.lastErrorMessage != nil)

        completerClient.searchResults = [
            .init(title: "Baker Street", subtitle: "London"),
            .init(title: "Baker Street", subtitle: "London"),
            .init(title: "Oxford Circus", subtitle: "London")
        ]

        // When
        completerClient.simulateDidUpdateResults()

        // Then
        #expect(model.lastErrorMessage == nil)
        #expect(model.results.count == 2)
        #expect(model.results[0] == .init(title: "Baker Street", subtitle: "London"))
        #expect(model.results[1] == .init(title: "Oxford Circus", subtitle: "London"))
    }

    @Test
    func didFailWithErrorPublishesLocalizedDescription() {
        // Given
        let completerClient = StubLocalSearchCompleterClient()
        let model = LocalSearchResultsStore(completerClient: completerClient)

        // When
        completerClient.simulateDidFailWithError(TestError.expected)

        // Then
        #expect(model.lastErrorMessage == TestError.expected.localizedDescription)
    }

    @Test
    func limitingResultsToRegionRequiresTheCompleterToStayInIt() {
        // Given
        let completerClient = StubLocalSearchCompleterClient()
        let region = MKCoordinateRegion(
            center: .init(latitude: 51.5, longitude: -0.1),
            span: .init(latitudeDelta: 0.4, longitudeDelta: 0.8)
        )

        // When
        _ = LocalSearchResultsStore(completerClient: completerClient, searchRegion: region, limitsResultsToRegion: true)

        // Then
        #expect(completerClient.region.center.latitude == 51.5)
        #expect(completerClient.region.span.longitudeDelta == 0.8)
        #expect(completerClient.regionPriority == .required)
    }

    @Test
    func notLimitingResultsLeavesTheCompleterRegionAlone() {
        // Given
        let completerClient = StubLocalSearchCompleterClient()

        // When
        _ = LocalSearchResultsStore(completerClient: completerClient)

        // Then
        #expect(completerClient.region.span.latitudeDelta == 0)
        #expect(completerClient.regionPriority == .default)
    }

    @Test
    func completedQueryIsTheQueryTheResultsAnswer() {
        // Given
        let completerClient = StubLocalSearchCompleterClient()
        let model = LocalSearchResultsStore(completerClient: completerClient)
        model.searchForPlaces(matching: "angel")
        completerClient.simulateDidUpdateResults()
        #expect(model.completedQuery == "angel")

        // When
        model.searchForPlaces(matching: "angel islington")

        // Then
        #expect(model.completedQuery == nil)
        completerClient.simulateDidUpdateResults()
        #expect(model.completedQuery == "angel islington")
    }

    @Test
    func aFailedQueryCompletesWithNoResults() {
        // Given
        let completerClient = StubLocalSearchCompleterClient()
        let model = LocalSearchResultsStore(completerClient: completerClient)
        completerClient.searchResults = [.init(title: "Angel", subtitle: "London")]
        completerClient.simulateDidUpdateResults()
        model.searchForPlaces(matching: "angel")

        // When
        completerClient.simulateDidFailWithError(TestError.expected)

        // Then
        #expect(model.completedQuery == "angel")
        #expect(model.results.isEmpty)
    }
}

private enum TestError: Error {
    case expected
}

private final class StubLocalSearchCompleterClient: LocalSearchCompleterClientType, @unchecked Sendable {
    var queryFragment: String = ""
    var resultTypes: MKLocalSearchCompleter.ResultType = []
    var region = MKCoordinateRegion()
    var regionPriority = MKLocalSearchRegionPriority.default
    var searchResults: [LocationName] = []

    private(set) var cancelCallCount = 0
    private weak var delegate: MKLocalSearchCompleterDelegate?

    func cancel() {
        cancelCallCount += 1
    }

    func setDelegate(_ delegate: MKLocalSearchCompleterDelegate) {
        self.delegate = delegate
    }

    func simulateDidUpdateResults() {
        delegate?.completerDidUpdateResults?(MKLocalSearchCompleter())
    }

    func simulateDidFailWithError(_ error: Error) {
        delegate?.completer?(MKLocalSearchCompleter(), didFailWithError: error)
    }
}
