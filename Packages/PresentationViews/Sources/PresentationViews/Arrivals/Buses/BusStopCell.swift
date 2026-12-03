import Models
import SwiftUI

/// A bus stop on its own, away from its place, e.g. in Favourites or Recent.
struct BusStopCell: View {

    let stop: BusStop

    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 12) {
            BusStopTile(letter: stop.letter)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            VStack(alignment: .leading, spacing: 4) {
                Text(stop.name)
                Group {
                    if stop.isHailAndRide {
                        Text(.busStopHailAndRide)
                    }
                    if let towards = stop.towards {
                        Text(.busStopTowards(towards))
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                BusRouteTags(routes: stop.routes)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stop.accessibilityLabel(locale: locale))
    }
}

extension BusStop {
    func accessibilityLabel(locale: Locale) -> String {
        [name, accessibilityDescription(locale: locale)].joined(separator: ", ")
    }

    /// The stop's letter, whether it's hail & ride, its direction and routes, starting with `leadingRoute`, without its name.
    func accessibilityDescription(locale: Locale, leadingRoute: String? = nil) -> String {
        let parts = [
            letter.map { String(localized: .busStopLetter($0)) },
            isHailAndRide ? String(localized: .busStopHailAndRide) : nil,
            towards.map { String(localized: .busStopTowards($0)) },
            String(localized: .busStopRoutes(routes.movingToFront(leadingRoute).formatted(.list(type: .and).locale(locale))))
        ]
        return parts.compactMap { $0 }.joined(separator: ", ")
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    VStack(alignment: .leading, spacing: 16) {
        ForEach(BusStopDatabase.london.stops(ids: ["490000129D", "490000129R", "490001227E", "40004406070A"])) {
            BusStopCell(stop: $0)
        }
    }
    .frame(width: 360)
    .padding()
}
