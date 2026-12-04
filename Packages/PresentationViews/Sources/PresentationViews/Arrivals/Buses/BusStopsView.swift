import MapKit
import Models
import Shared
import SwiftUI

/// Arrivals' Buses mode: favourite stops, then a map of the nearby stops above the nearest of them, grouped into
/// places, then recent stops. Only the recent stops show while search is active.
public struct BusStopsView: View {

    public enum Action: Sendable {
        case tappedStop(BusStop)
        case tappedMap
        case tappedFindStop
        case tappedRefreshNearby
        case tappedClearRecents
        case removeRecent(BusStop.ID)
        case reorderFavourites([BusStop.ID])
        case removeFavourites([BusStop.ID])
    }

    let favourites: [BusStop]
    let recents: [BusStop]
    let nearby: [BusPlace]
    let userLocation: LocationCoordinate?
    let mapPlaces: [BusPlace]
    let locationAccess: LocationAccess
    let onAction: (Action) -> Void

    private enum ScrollTarget {
        case map
    }

    private static let maxNearbyStopRows = 4

    @State private var editMode: EditMode = .inactive
    @State private var expandedPlaceIDs: Set<BusPlace.ID> = []
    @Environment(\.isSearching) private var isSearching

    private var canEditFavourites: Bool { !favourites.isEmpty }

    private var visibleNearby: [BusPlace] { nearby.prefix(fittingStopRows: Self.maxNearbyStopRows) }

    public init(
        favourites: [BusStop],
        recents: [BusStop],
        nearby: [BusPlace],
        userLocation: LocationCoordinate?,
        mapPlaces: [BusPlace],
        locationAccess: LocationAccess,
        onAction: @escaping (Action) -> Void
    ) {
        self.favourites = favourites
        self.recents = recents
        self.nearby = nearby
        self.userLocation = userLocation
        self.mapPlaces = mapPlaces
        self.locationAccess = locationAccess
        self.onAction = onAction
    }

    public var body: some View {
        content
            .onChange(of: Set(nearby.map(\.id))) {
                expandedPlaceIDs = []
            }
            .defaultMaxWidthWithFullBackground()
            .environment(\.editMode, $editMode)
            .onChange(of: canEditFavourites) {
                if !canEditFavourites { editMode = .inactive }
            }
    }

    @ViewBuilder private var content: some View {
        if isSearching {
            RecentStopsList(
                stops: recents,
                emptyTitle: .searchEmptyBusesTitle,
                emptyDescription: .searchEmptyBusesDescription,
                onAction: handleRecentsAction
            ) { stop in
                recentStopButton(for: stop)
            }
        } else {
            landingList
        }
    }

    private var landingList: some View {
        ScrollViewReader { proxy in
            List {
                favouritesSection
                NearbySection(
                    title: .searchNearbySectionTitle,
                    locationAccess: locationAccess,
                    hasLocation: userLocation != nil,
                    isEmpty: nearby.isEmpty,
                    stopKind: .busStops,
                    onRefresh: { onAction(.tappedRefreshNearby) }
                ) {
                    mapRow
                } rows: {
                    ForEach(visibleNearby) { place in
                        BusPlaceCell(place: place, isExpanded: expandedPlaceIDs.contains(place.id)) { action in
                            handlePlaceAction(action, in: place)
                        }
                    }
                }
                NearbyMapButton(
                    title: .nearbyBusStopsFindMoreButtonTitle,
                    mapID: ScrollTarget.map,
                    scrollProxy: proxy
                ) { onAction(.tappedMap) }
                if !recents.isEmpty {
                    RecentStopsSection(stops: recents, onAction: handleRecentsAction) { stop in
                        recentStopButton(for: stop)
                    }
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.BusStops.list)
    }

    private var mapRow: some View {
        NearbyBusStopsMap(places: mapPlaces.prefix(fittingStopRows: Self.maxNearbyStopRows), userLocation: userLocation) {
            onAction(.tappedMap)
        }
        .listRowInsets(EdgeInsets())
        .id(ScrollTarget.map)
    }

    private var favouritesSection: some View {
        Section {
            if favourites.isEmpty {
                NoFavouritesHintRow(
                    subtitle: .arrivalsNoFavouritesBusSubtitle,
                    onFind: { onAction(.tappedFindStop) }
                )
            } else {
                ForEach(favourites) { stop in
                    FavouriteBusStopCell(stop: stop) {
                        onAction(.tappedStop(stop))
                    }
                }
                .onMove(perform: moveFavourites)
                .onDelete(perform: removeFavourites)
                .moveDisabled(favourites.count < 2)
                // Empty swipe actions replace onDelete's swipe-to-delete, so stops are only removable from edit mode
                .swipeActions {}
            }
        } header: {
            HStack {
                LineGroupSectionHeader(title: .globalFavourites, imageName: "star.fill")
                Spacer()
                if canEditFavourites {
                    EditModeButton(editMode: $editMode)
                }
            }
            .secondarySectionHeaderStyle()
        }
        .lineGroupListRowStyle()
    }

    private func recentStopButton(for stop: BusStop) -> some View {
        Button {
            onAction(.tappedStop(stop))
        } label: {
            BusStopCell(stop: stop)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.BusStops.recentStop(stop.id))
    }

    private func handleRecentsAction<Row>(_ action: RecentStopsSection<BusStop, Row>.Action) {
        switch action {
        case .remove(let stop):
            onAction(.removeRecent(stop.id))
        case .clearAll:
            onAction(.tappedClearRecents)
        }
    }

    private func moveFavourites(fromOffsets source: IndexSet, toOffset destination: Int) {
        var reorderedIDs = favourites.map(\.id)
        reorderedIDs.move(fromOffsets: source, toOffset: destination)
        onAction(.reorderFavourites(reorderedIDs))
    }

    private func removeFavourites(atOffsets offsets: IndexSet) {
        let removedIDs = offsets.map { favourites[$0].id }
        withAnimation { onAction(.removeFavourites(removedIDs)) }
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

private struct FavouriteBusStopCell: View {

    let stop: BusStop
    let onTap: () -> Void

    @Environment(\.editMode) private var editMode

    var body: some View {
        Group {
            if editMode?.wrappedValue.isEditing == true {
                BusStopCell(stop: stop)
            } else {
                Button(action: onTap) {
                    BusStopCell(stop: stop)
                }
                .buttonStyle(.plain)
            }
        }
        .accessibilityIdentifier(AccessibilityID.BusStops.favouriteStop(stop.id))
    }
}

// MARK: - Previews

private struct Previewer: View {
    var location = LocationCoordinate(lat: 51.530823, lon: -0.123821)
    var locationAccessState: LocationAccess.State = .allowed(.loaded)
    var placeCount = 30
    var favouriteIDs = ["490000129D", "490000129R"]
    var recentIDs = ["490000129E"]
    var isSearchPresented = false

    private var places: [BusPlace] {
        BusStopDatabase.london.nearbyPlaces(to: location, within: 500, limit: placeCount)
    }

    var body: some View {
        NavigationStack {
            BusStopsView(
                favourites: BusStopDatabase.london.stops(ids: favouriteIDs),
                recents: BusStopDatabase.london.stops(ids: recentIDs),
                nearby: places,
                userLocation: location,
                mapPlaces: BusStopDatabase.london.nearbyPlaces(to: location, within: 500, limit: 30),
                locationAccess: .init(state: locationAccessState) {},
                onAction: { print($0) }
            )
            .navigationTitle("Live arrivals")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: .constant(""), isPresented: .constant(isSearchPresented))
        }
    }
}

#Preview("King's Cross") {
    Previewer()
}

#Preview("Searching - recents") {
    Previewer(recentIDs: ["490000129E", "490000129D", "490000129R"], isSearchPresented: true)
}

#Preview("Searching - no recents") {
    Previewer(recentIDs: [], isSearchPresented: true)
}

#Preview("No favourites or recents") {
    Previewer(favouriteIDs: [], recentIDs: [])
}

#Preview("Totteridge & Whetstone") {
    Previewer(location: LocationCoordinate(lat: 51.6302, lon: -0.1791))
}

#Preview("Location off") {
    Previewer(location: LocationCoordinate(lat: 51.5080, lon: -0.1281), locationAccessState: .denied, placeCount: 0)
}

#Preview("Location failure - no stops") {
    Previewer(locationAccessState: .allowed(.failure(errorMessage: "Location unavailable")), placeCount: 0)
}
