import Models
import Shared
import SwiftUI

struct BusPlaceCell: View {

    enum Action: Sendable {
        case tappedStop(BusStop)
        case tappedMoreStops
    }

    let place: BusPlace
    let isExpanded: Bool
    var showsLocality = false
    var leadingRoute: String?
    let onAction: (Action) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    nonisolated private static let collapsedStopCount = 2

    nonisolated private static func isCollapsible(_ place: BusPlace) -> Bool {
        place.stops.count > collapsedStopCount + 1
    }

    nonisolated static func collapsedStopRowCount(of place: BusPlace) -> Int {
        isCollapsible(place) ? collapsedStopCount : place.stops.count
    }

    private var visibleStops: [BusPlace.Stop] {
        Self.isCollapsible(place) && !isExpanded ? Array(place.stops.prefix(Self.collapsedStopCount)) : place.stops
    }

    private var hiddenStopCount: Int { place.stops.count - visibleStops.count }

    private var onlyStop: BusStop? { place.stops.count == 1 ? place.stops.first?.stop : nil }

    @ViewBuilder var body: some View {
        if let onlyStop {
            onlyStopButton(for: onlyStop)
        } else {
            stopList
        }
    }

    private func onlyStopButton(for stop: BusStop) -> some View {
        Button {
            onAction(.tappedStop(stop))
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                header
                stopLabel(for: stop)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            [place.name, locality, formattedDistance, stop.accessibilityDescription(locale: locale, leadingRoute: leadingRoute)]
                .compactMap { $0 }
                .joined(separator: ", ")
        )
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.BusPlace.stop(stop.id))
    }

    private var stopList: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            ForEach(visibleStops, id: \.stop.id) { placeStop in
                stopButton(for: placeStop.stop)
            }
            if hiddenStopCount > 0 {
                Button {
                    withAnimation { onAction(.tappedMoreStops) }
                } label: {
                    Text(.nearbyBusStopsMore(hiddenStopCount))
                        .font(.subheadline)
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder private var header: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                placeTitle
                distanceText
            }
        } else {
            HStack {
                placeTitle
                Spacer()
                distanceText
            }
        }
    }

    private var placeTitle: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(place.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.secondary)
            if let locality {
                Text(locality)
                    .font(.footnote)
                    .foregroundStyle(Color.secondary)
            }
        }
    }

    @ViewBuilder private var distanceText: some View {
        if let formattedDistance {
            Text(formattedDistance)
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
        }
    }

    private var locality: String? {
        showsLocality ? place.locality : nil
    }

    private var formattedDistance: String? {
        place.distance.map { distance in
            Measurement(value: distance, unit: UnitLength.meters)
                .formatted(.measurement(width: .abbreviated, usage: .road).locale(locale))
        }
    }

    private func stopButton(for stop: BusStop) -> some View {
        Button {
            onAction(.tappedStop(stop))
        } label: {
            stopLabel(for: stop)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stop.accessibilityDescription(locale: locale, leadingRoute: leadingRoute))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.BusPlace.stop(stop.id))
    }

    private func stopLabel(for stop: BusStop) -> some View {
        HStack(spacing: 12) {
            BusStopTile(letter: stop.letter)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            VStack(alignment: .leading, spacing: 4) {
                Group {
                    if stop.isHailAndRide {
                        Text(.busStopHailAndRide)
                    }
                    if let towards = stop.towards {
                        Text(.busStopTowards(towards))
                    }
                }
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                BusRouteTags(routes: stop.routes, leadingRoute: leadingRoute)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
    }
}

extension [BusPlace] {
    /// The nearest whole places whose collapsed stop rows fit in `maxStopRows`, and always the nearest place.
    func prefix(fittingStopRows maxStopRows: Int) -> [BusPlace] {
        var stopRowCount = 0
        var fittingPlaces: [BusPlace] = []
        for place in self {
            stopRowCount += BusPlaceCell.collapsedStopRowCount(of: place)
            guard fittingPlaces.isEmpty || stopRowCount <= maxStopRows else { break }
            fittingPlaces.append(place)
        }
        return fittingPlaces
    }
}

// MARK: - Previews

private struct Previewer: View {
    let placeID: BusPlace.ID

    private var place: BusPlace? {
        BusStopDatabase.london
            .nearbyPlaces(to: LocationCoordinate(lat: 51.6302, lon: -0.1791), within: 500, limit: 30)
            .first { $0.id == placeID }
    }

    var body: some View {
        List {
            if let place {
                BusPlaceCell(place: place, isExpanded: false) { print($0) }
            }
        }
    }
}

#Preview("One stop") {
    Previewer(placeID: "490015488M")
}

#Preview("Two stops") {
    Previewer(placeID: "490014562W")
}
