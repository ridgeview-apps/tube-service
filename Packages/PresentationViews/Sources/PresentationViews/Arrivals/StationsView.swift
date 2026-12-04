import Shared
import SwiftUI
import Models

public struct StationsView: View {

    public enum Content: Sendable {
        case browse(favourites: [StopRow], recents: [StopRow], nearby: [StopRow])
        case searchResults(searchTerm: String, stations: [StopRow])
    }

    public enum Action: Sendable {
        case tappedStation(Station)
        case tappedMap
        case tappedFindStation
        case tappedRefreshNearby
        case tappedClearRecents
        case removeRecent(Station.ID)
        case reorderFavourites([Station.ID])
        case removeFavourites([Station.ID])
    }

    let content: Content
    let userLocation: LocationCoordinate?
    let mapStations: [Station]
    let locationAccess: LocationAccess
    let onAction: (Action) -> Void

    private enum ScrollTarget {
        case map
    }

    @State private var editMode: EditMode = .inactive
    @Environment(\.isSearching) private var isSearching

    private var favourites: [StopRow] {
        guard case .browse(let favourites, _, _) = content else { return [] }
        return favourites
    }

    private var canReorderFavourites: Bool { favourites.count > 1 }

    private var canEditFavourites: Bool { !favourites.isEmpty }

    private var nearby: [StopRow] {
        guard case .browse(_, _, let nearby) = content else { return [] }
        return nearby
    }

    // MARK: - Init

    public init(
        content: Content,
        userLocation: LocationCoordinate?,
        mapStations: [Station],
        locationAccess: LocationAccess,
        onAction: @escaping (Action) -> Void
    ) {
        self.content = content
        self.userLocation = userLocation
        self.mapStations = mapStations
        self.locationAccess = locationAccess
        self.onAction = onAction
    }

    // MARK: Layout

    public var body: some View {
        contentView
            .defaultMaxWidthWithFullBackground()
            .environment(\.editMode, $editMode)
            .onChange(of: canEditFavourites) {
                if !canEditFavourites { editMode = .inactive }
            }
    }

    @ViewBuilder private var contentView: some View {
        switch content {
        case .browse(_, let recents, _) where isSearching:
            RecentStopsList(
                stops: recents,
                emptyTitle: .searchEmptyTitle,
                emptyDescription: .searchEmptyDescription,
                onAction: handleRecentsAction
            ) { row in
                stationButton(for: row)
            }
        case .browse(let favourites, let recents, _):
            browseList(favourites: favourites, recents: recents)
        case .searchResults(let searchTerm, let stations) where stations.isEmpty:
            ContentUnavailableView.search(text: searchTerm)
        case .searchResults(_, let stations):
            List {
                Section {
                    ForEach(stations) { row in
                        stationButton(for: row)
                    }
                }
                .lineGroupListRowStyle()
            }
            .listSectionSpacing(.compact)
        }
    }

    private func browseList(favourites: [StopRow], recents: [StopRow]) -> some View {
        ScrollViewReader { proxy in
            List {
                favouritesSection(favourites)
                NearbySection(
                    title: .searchNearbySectionTitle,
                    locationAccess: locationAccess,
                    hasLocation: userLocation != nil,
                    isEmpty: nearby.isEmpty,
                    stopKind: .stations,
                    onRefresh: { onAction(.tappedRefreshNearby) }
                ) {
                    mapRow
                } rows: {
                    ForEach(nearby) { row in
                        Button {
                            handleTap(on: row)
                        } label: {
                            StopRowCell(row: row)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(AccessibilityID.Nearby.station(row.stationID))
                    }
                }
                NearbyMapButton(
                    title: .nearbyStationsFindMoreButtonTitle,
                    mapID: ScrollTarget.map,
                    scrollProxy: proxy
                ) { onAction(.tappedMap) }
                if !recents.isEmpty {
                    RecentStopsSection(stops: recents, onAction: handleRecentsAction) { row in
                        stationButton(for: row)
                    }
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.Stations.list)
    }

    private var mapRow: some View {
        NearbyStationsMap(stations: mapStations, userLocation: userLocation) { onAction(.tappedMap) }
            .listRowInsets(EdgeInsets())
            .id(ScrollTarget.map)
    }

    @ViewBuilder private func favouritesSection(_ favourites: [StopRow]) -> some View {
        Section {
            if favourites.isEmpty {
                noFavouritesHintRow
            } else {
                ForEach(favourites) { row in
                    FavouriteStopRowCell(row: row) {
                        handleTap(on: row)
                    }
                }
                .onMove(perform: moveFavourites)
                .onDelete(perform: removeFavourites)
                .moveDisabled(!canReorderFavourites)
                // Empty swipe actions replace onDelete's swipe-to-delete, so stations are only removable from
                // edit mode. Toggling deleteDisabled with edit mode instead stops the delete controls animating in.
                .swipeActions {}
            }
        } header: {
            HStack {
                LineGroupSectionHeader(
                    title: .globalFavourites,
                    imageName: "star.fill"
                )
                Spacer()
                if canEditFavourites {
                    EditModeButton(editMode: $editMode)
                }
            }
            .secondarySectionHeaderStyle()
        }
        .lineGroupListRowStyle()
    }

    private var noFavouritesHintRow: some View {
        NoFavouritesHintRow(
            subtitle: .arrivalsNoFavouritesSubtitle,
            onFind: { onAction(.tappedFindStation) }
        )
    }

    private func stationButton(for row: StopRow) -> some View {
        Button {
            handleTap(on: row)
        } label: {
            StopRowCell(row: row)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Stations.station(row.stationID))
    }

    private func handleRecentsAction<Row>(_ action: RecentStopsSection<StopRow, Row>.Action) {
        switch action {
        case .remove(let row):
            onAction(.removeRecent(row.stationID))
        case .clearAll:
            onAction(.tappedClearRecents)
        }
    }

    private func handleTap(on row: StopRow) {
        switch row.kind {
        case .station(let station):
            onAction(.tappedStation(station))
        }
    }

    private func moveFavourites(fromOffsets source: IndexSet, toOffset destination: Int) {
        var reorderedStationIDs = favourites.map(\.stationID)
        reorderedStationIDs.move(fromOffsets: source, toOffset: destination)
        onAction(.reorderFavourites(reorderedStationIDs))
    }

    private func removeFavourites(atOffsets offsets: IndexSet) {
        let removedStationIDs = offsets.map { favourites[$0].stationID }
        withAnimation { onAction(.removeFavourites(removedStationIDs)) }
    }
}


private struct FavouriteStopRowCell: View {

    let row: StopRow
    let onTap: () -> Void

    @Environment(\.editMode) private var editMode

    private var isEditing: Bool { editMode?.wrappedValue.isEditing == true }

    var body: some View {
        Group {
            if isEditing {
                // A plain row while editing: it's dragged as a whole station, and a tap mustn't navigate away
                StopRowCell(row: row)
            } else {
                Button(action: onTap) {
                    StopRowCell(row: row)
                }
                .buttonStyle(.plain)
            }
        }
        .accessibilityIdentifier(AccessibilityID.Stations.favouriteStation(row.stationID))
    }
}


private extension StopRow {
    var stationID: Station.ID {
        switch kind {
        case .station(let station): station.id
        }
    }
}


// MARK: - Previews

import ModelStubs

private struct Previewer: View {
    var favourites: [StopRow] = previewFavourites
    var recents: [StopRow] = previewRecents
    var nearby: [StopRow] = previewNearby
    var searchResults: (searchTerm: String, stations: [StopRow])?
    var userLocation: LocationCoordinate? = LocationCoordinate(lat: 51.6302, lon: -0.1791)
    var locationAccessState: LocationAccess.State = .allowed(.loaded)
    var isSearchPresented = false

    private var content: StationsView.Content {
        if let searchResults {
            .searchResults(searchTerm: searchResults.searchTerm, stations: searchResults.stations)
        } else {
            .browse(favourites: favourites, recents: recents, nearby: nearby)
        }
    }

    var body: some View {
        NavigationStack {
            StationsView(
                content: content,
                userLocation: userLocation,
                mapStations: previewNearbyStations.map(\.station),
                locationAccess: .init(state: locationAccessState) {
                    print("Permissions requested")
                },
                onAction: { print($0) }
            )
            .navigationTitle("Live arrivals")
            .searchable(text: .constant(""), isPresented: .constant(isSearchPresented))
        }
    }
}

private let previewFavourites = ModelStubs.stations
    .favourites(matching: [
        .station(id: "HUBKGX"),  // King's Cross & St Pancras International
        .station(id: "HUBPAD"),  // Paddington
        .station(id: "940GZZLUHBT")  // High Barnet
    ])
    .map { StopRow(station: $0) }

private let previewRecents = [ModelStubs.eastFinchleyStation].map { StopRow(station: $0) }

private let previewNearbyStations = [
    ModelStubs.nearbyStationWoodsidePark,
    ModelStubs.nearbyStationWestFinchley,
    ModelStubs.nearbyStationTotteridgeAndWhetstone
]

private let previewNearby = previewNearbyStations.map(StopRow.init)

#Preview("Favourites, recents and nearby") {
    Previewer()
}

#Preview("Searching - recents") {
    Previewer(
        recents: [ModelStubs.eastFinchleyStation, ModelStubs.finchleyCentralStation].map { StopRow(station: $0) },
        isSearchPresented: true
    )
}

#Preview("Searching - no recents") {
    Previewer(recents: [], isSearchPresented: true)
}

#Preview("New user - location not asked") {
    Previewer(favourites: [], recents: [], nearby: [], locationAccessState: .notAsked)
}

#Preview("New user - location off") {
    Previewer(favourites: [], recents: [], nearby: [], locationAccessState: .denied)
}

#Preview("Locating - first location") {
    Previewer(nearby: [], userLocation: nil, locationAccessState: .allowed(.loading))
}

#Preview("Location update failure") {
    // Keeps the last nearby stations, as the store does when a refresh fails
    Previewer(locationAccessState: .allowed(.failure(errorMessage: "Location unavailable")))
}

#Preview("Location failure - no stations") {
    Previewer(nearby: [], locationAccessState: .allowed(.failure(errorMessage: "Location unavailable")))
}

#Preview("New user - location allowed") {
    Previewer(favourites: [], recents: [])
}

#Preview("Search results") {
    Previewer(
        searchResults: (
            searchTerm: "finchley",
            stations: [ModelStubs.eastFinchleyStation, ModelStubs.finchleyCentralStation, ModelStubs.westFinchleyStation].map { StopRow(station: $0) }
        )
    )
}

#Preview("Search - no results") {
    Previewer(searchResults: (searchTerm: "xyz", stations: []))
}
