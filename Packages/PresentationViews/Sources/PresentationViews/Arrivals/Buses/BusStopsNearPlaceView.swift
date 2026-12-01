import Models
import SwiftUI

public struct BusStopsNearPlaceView: View {

    public enum Action: Sendable {
        case tappedStop(BusStop)
        case tappedMap
        case tappedRetry
    }

    public enum Status: Sendable {
        case loading
        case failed
        case loaded(BusStopMapView.Place, places: [BusPlace])
    }

    let status: Status
    let onAction: (Action) -> Void

    @State private var expandedPlaceIDs: Set<BusPlace.ID> = []

    public init(status: Status, onAction: @escaping (Action) -> Void) {
        self.status = status
        self.onAction = onAction
    }

    public var body: some View {
        content
            .defaultMaxWidthWithFullBackground()
    }

    @ViewBuilder private var content: some View {
        switch status {
        case .loading:
            ProgressView()
        case .failed:
            ContentUnavailableView {
                Label {
                    Text(.busPlaceUnavailableTitle)
                } icon: {
                    Image(systemName: "mappin.slash")
                }
            } actions: {
                Button(.globalTryAgain) {
                    onAction(.tappedRetry)
                }
                .buttonStyle(.borderedProminent)
            }
        case .loaded(let place, let places):
            stopsList(around: place, places: places)
        }
    }

    private func stopsList(around place: BusStopMapView.Place, places: [BusPlace]) -> some View {
        List {
            Section {
                NearbyBusStopsMap(places: places, center: place.coordinate, place: place) { onAction(.tappedMap) }
                    .listRowInsets(EdgeInsets())
                if places.isEmpty {
                    Text(.busPlaceNoStopsTitle)
                        .foregroundStyle(.secondary)
                }
                ForEach(places) { place in
                    BusPlaceCell(place: place, isExpanded: expandedPlaceIDs.contains(place.id)) { action in
                        handlePlaceAction(action, in: place)
                    }
                }
            } header: {
                LineGroupSectionHeader(title: .busPlaceNearbySectionHeaderTitle, imageName: "bus")
                    .secondarySectionHeaderStyle()
            }
            .lineGroupListRowStyle()
        }
        .listSectionSpacing(.compact)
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

// MARK: - Previews

private struct Previewer: View {
    let placeName: String
    var center: LocationCoordinate? = LocationCoordinate(lat: 51.5309, lon: -0.1233)

    private var status: BusStopsNearPlaceView.Status {
        guard let center else { return .failed }
        return .loaded(
            BusStopMapView.Place(name: LocationName(title: placeName, subtitle: ""), coordinate: center),
            places: BusStopDatabase.london.nearbyPlaces(to: center, within: 500, limit: 30)
        )
    }

    var body: some View {
        NavigationStack {
            BusStopsNearPlaceView(status: status) { print($0) }
                .navigationTitle(placeName)
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview("British Library") {
    Previewer(placeName: "British Library")
}

#Preview("No stops nearby") {
    Previewer(placeName: "Epping Forest", center: LocationCoordinate(lat: 51.6650, lon: 0.0450))
}

#Preview("Failed") {
    Previewer(placeName: "Somewhere", center: nil)
}
