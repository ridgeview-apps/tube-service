import Models
import SwiftUI

public struct BusStopSearchResultsView: View {

    public enum Action: Sendable {
        case tappedStop(BusStop)
    }

    public enum Results: Sendable {
        case stopsWithCode([BusStop])
        case stopsOnRoute(String, places: [BusPlace])
        case nameMatches([BusPlace])
    }

    let searchTerm: String
    let results: Results
    let onAction: (Action) -> Void

    @State private var expandedPlaceIDs: Set<BusPlace.ID> = []

    public init(searchTerm: String, results: Results, onAction: @escaping (Action) -> Void) {
        self.searchTerm = searchTerm
        self.results = results
        self.onAction = onAction
    }

    public var body: some View {
        content
            .defaultMaxWidthWithFullBackground()
    }

    @ViewBuilder private var content: some View {
        if codeStops.isEmpty && places.isEmpty {
            ContentUnavailableView.search(text: searchTerm)
        } else {
            List {
                Section {
                    ForEach(codeStops) { stop in
                        Button {
                            onAction(.tappedStop(stop))
                        } label: {
                            BusStopCell(stop: stop)
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(places) { place in
                        BusPlaceCell(
                            place: place,
                            isExpanded: expandedPlaceIDs.contains(place.id),
                            showsLocality: namesInSeveralAreas.contains(place.name),
                            leadingRoute: route
                        ) { action in
                            handlePlaceAction(action, in: place)
                        }
                    }
                } header: {
                    if let route {
                        LineGroupSectionHeader(title: .busSearchRouteSectionHeaderTitle(route), imageName: "bus")
                            .secondarySectionHeaderStyle()
                    }
                }
                .lineGroupListRowStyle()
            }
            .listSectionSpacing(.compact)
            .onChange(of: Set(places.map(\.id))) {
                expandedPlaceIDs = []
            }
        }
    }

    private var codeStops: [BusStop] {
        guard case .stopsWithCode(let stops) = results else { return [] }
        return stops
    }

    private var route: String? {
        guard case .stopsOnRoute(let route, _) = results else { return nil }
        return route
    }

    private var places: [BusPlace] {
        switch results {
        case .stopsWithCode: []
        case .stopsOnRoute(_, let places), .nameMatches(let places): places
        }
    }

    private var namesInSeveralAreas: Set<String> { places.namesInSeveralAreas }

    private func handlePlaceAction(_ action: BusPlaceCell.Action, in place: BusPlace) {
        switch action {
        case .tappedStop(let stop):
            onAction(.tappedStop(stop))
        case .tappedMoreStops:
            expandedPlaceIDs.insert(place.id)
        }
    }
}

extension [BusPlace] {
    var namesInSeveralAreas: Set<String> {
        Set(Dictionary(grouping: self, by: \.name).filter { Set($0.value.map(\.locality)).count > 1 }.keys)
    }
}

// MARK: - Previews

private struct Previewer: View {
    let searchTerm: String
    var location: LocationCoordinate? = LocationCoordinate(lat: 51.530823, lon: -0.123821)

    private var results: BusStopSearchResultsView.Results {
        let database = BusStopDatabase.london
        if let stopCode = BusStop.stopCode(in: searchTerm) {
            return .stopsWithCode(database.stops(code: stopCode))
        }
        if let route = database.route(matching: searchTerm) {
            return .stopsOnRoute(route, places: database.places(onRoute: route, near: location))
        }
        return .nameMatches(database.searchPlaces(matching: searchTerm, near: location, limit: 30))
    }

    var body: some View {
        NavigationStack {
            BusStopSearchResultsView(searchTerm: searchTerm, results: results) { print($0) }
                .navigationTitle("Live arrivals")
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview("Holloway Road") {
    Previewer(searchTerm: "holloway road", location: LocationCoordinate(lat: 51.5526, lon: -0.1132))
}

#Preview("Abbey Road - location off") {
    Previewer(searchTerm: "abbey road", location: nil)
}

#Preview("King's Cross") {
    Previewer(searchTerm: "kings cross")
}

#Preview("Stop code") {
    Previewer(searchTerm: "54174")
}

#Preview("Route 73") {
    Previewer(searchTerm: "73", location: LocationCoordinate(lat: 51.5322, lon: -0.1058))
}

#Preview("Route 73 - location off") {
    Previewer(searchTerm: "73", location: nil)
}

#Preview("No results") {
    Previewer(searchTerm: "xyzzy")
}
