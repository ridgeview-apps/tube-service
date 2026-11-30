import Models
import SwiftUI

public struct BusStopSearchResultsView: View {

    public enum Action: Sendable {
        case tappedStop(BusStop)
    }

    let searchTerm: String
    let codeStops: [BusStop]
    let places: [BusPlace]
    let onAction: (Action) -> Void

    @State private var expandedPlaceIDs: Set<BusPlace.ID> = []

    private var repeatedPlaceNames: Set<String> { places.repeatedNames }

    public init(
        searchTerm: String,
        codeStops: [BusStop],
        places: [BusPlace],
        onAction: @escaping (Action) -> Void
    ) {
        self.searchTerm = searchTerm
        self.codeStops = codeStops
        self.places = places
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
                            showsLocality: repeatedPlaceNames.contains(place.name)
                        ) { action in
                            handlePlaceAction(action, in: place)
                        }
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
    var repeatedNames: Set<String> {
        Set(Dictionary(grouping: map(\.name)) { $0 }.filter { $0.value.count > 1 }.keys)
    }
}

// MARK: - Previews

private struct Previewer: View {
    let searchTerm: String
    var location: LocationCoordinate? = LocationCoordinate(lat: 51.530823, lon: -0.123821)

    private var stopCode: String? { BusStop.stopCode(in: searchTerm) }

    private var codeStops: [BusStop] {
        stopCode.map { BusStopDatabase.london.stops(code: $0) } ?? []
    }

    private var places: [BusPlace] {
        guard stopCode == nil else { return [] }
        return BusStopDatabase.london.searchPlaces(matching: searchTerm, near: location, limit: 30)
    }

    var body: some View {
        NavigationStack {
            BusStopSearchResultsView(searchTerm: searchTerm, codeStops: codeStops, places: places) { print($0) }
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

#Preview("No results") {
    Previewer(searchTerm: "xyzzy")
}
