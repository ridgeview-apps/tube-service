import Models
import SwiftUI

/// A station with its line names written out, e.g. on the map's card.
struct StationCell: View {

    let station: Station

    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 12) {
            LineColourTile(lineIDs: station.sortedLineIDs, size: 30)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            VStack(alignment: .leading, spacing: 4) {
                Text(station.name)
                Text(station.lineNames(locale: locale))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(station.accessibilityLabel(locale: locale))
    }
}

extension Station {
    func lineNames(locale: Locale) -> String {
        sortedLineIDs.map(\.name).formatted(.list(type: .and).locale(locale))
    }

    func accessibilityLabel(locale: Locale) -> String {
        [name, lineNames(locale: locale)].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

// MARK: - Previews

import ModelStubs

#Preview {
    List {
        StationCell(station: ModelStubs.kingsCrossStation)
        StationCell(station: ModelStubs.eastFinchleyStation)
    }
}
