import Models
import Shared
import SwiftUI

/// The nearby stops, or the location access, loading, empty or failure row in their place, below an optional map.
struct NearbySection<Map: View, Rows: View>: View {

    enum StopKind {
        case stations
        case busStops
    }

    var title: LocalizedStringResource?
    let locationAccess: LocationAccess
    let hasLocation: Bool
    let isEmpty: Bool
    let stopKind: StopKind
    let onRefresh: () -> Void
    @ViewBuilder let map: Map
    @ViewBuilder let rows: Rows

    private var noResultsText: LocalizedStringResource {
        switch stopKind {
        case .stations: .nearbyStationsNoResults
        case .busStops: .nearbyBusStopsNoResults
        }
    }

    private var allowLocationTitle: LocalizedStringResource {
        switch stopKind {
        case .stations: .locationAccessNearbyAllowTitle
        case .busStops: .locationAccessNearbyBusAllowTitle
        }
    }

    private var allowLocationSubtitle: LocalizedStringResource {
        switch stopKind {
        case .stations: .locationAccessNearbyAllowSubtitle
        case .busStops: .locationAccessNearbyBusAllowSubtitle
        }
    }

    private var locationOffSubtitle: LocalizedStringResource {
        switch stopKind {
        case .stations: .locationAccessNearbyOffSubtitle
        case .busStops: .locationAccessNearbyBusOffSubtitle
        }
    }

    var body: some View {
        Section {
            switch locationAccess.state {
            case .notAsked:
                allowLocationRow
                map
            case .denied:
                locationOffRow
                map
            case .allowed(let loadingState):
                if isCurrentLocationPending(loadingState) {
                    mapPlaceholder
                } else {
                    map
                }
                allowedRows(loadingState)
            }
        } header: {
            headerView
        }
        .lineGroupListRowStyle()
    }

    // The map falls back to central London without a location, which would flash up while one is still on its way
    private func isCurrentLocationPending(_ loadingState: LoadingState) -> Bool {
        guard !hasLocation else { return false }
        if case .failure = loadingState { return false }
        return true
    }

    private var mapPlaceholder: some View {
        ProgressView(.locationDetectionFinding)
            .frame(maxWidth: .infinity, minHeight: nearbyMapHeight)
    }

    @ViewBuilder private func allowedRows(_ loadingState: LoadingState) -> some View {
        switch loadingState {
        case .loaded where isEmpty:
            zeroResultsView
        case .failure where isEmpty:
            failureRow
        default:
            // A failed update keeps the last stops, which are usually still right
            rows
        }
    }

    @ViewBuilder private var headerView: some View {
        if let title {
            HStack {
                LineGroupSectionHeader(title: title, imageName: "location")
                Spacer()
                statusView
            }
            .secondarySectionHeaderStyle()
        } else {
            statusView
        }
    }

    @ViewBuilder private var statusView: some View {
        switch locationAccess.state {
        // While the location is pending, the map placeholder shows the spinner instead
        case .allowed(.loading) where hasLocation:
            LoadingStatusView(loadingState: .loading)
                .defaultLoadingStatusStyle()
        // Without stops, the failure row explains the error instead
        case .allowed(.failure) where !isEmpty:
            updateFailureView
        default:
            EmptyView()
        }
    }

    private var updateFailureView: some View {
        HStack(spacing: 8) {
            LoadingStatusView(
                loadingState: .failure(errorMessage: String(localized: .nearbyUpdateFailure))
            )
            .defaultLoadingStatusStyle()
            Button {
                onRefresh()
            } label: {
                Label(.refreshButtonTitle, systemImage: "arrow.clockwise")
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
            // The header's secondary style would otherwise grey it out
            .foregroundStyle(.tint)
        }
    }

    private var allowLocationRow: some View {
        Button {
            locationAccess.onRequestPermissions()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "location.fill")
                VStack(alignment: .leading, spacing: 2) {
                    Text(allowLocationTitle)
                    Text(allowLocationSubtitle)
                        .font(.footnote)
                        // A hierarchical style would be tinted by the button
                        .foregroundStyle(Color.secondary)
                }
            }
            .frame(minHeight: 52)
        }
    }

    private var locationOffRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "location.slash")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(.locationAccessNearbyOffTitle)
                Text(locationOffSubtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            OpenSettingsButton()
        }
        .frame(minHeight: 52)
    }

    private var zeroResultsView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(noResultsText)
            refreshButton
        }
    }

    private var failureRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(.locationDetectionFailure)
                Text(.nearbyLoadFailureSubtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                onRefresh()
            } label: {
                Text(.refreshButtonTitle)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.small)
        }
        .frame(minHeight: 52)
    }

    private var refreshButton: some View {
        Button {
            onRefresh()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.clockwise")
                Text(.refreshButtonTitle)
            }
        }
        .buttonStyle(.primary)
    }
}
