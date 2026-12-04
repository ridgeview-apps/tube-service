import Shared
import SwiftUI

struct RecentStopsList<Stop: Identifiable, Row: View>: View {

    let stops: [Stop]
    let emptyTitle: LocalizedStringResource
    let emptyDescription: LocalizedStringResource
    let onAction: (RecentStopsSection<Stop, Row>.Action) -> Void
    @ViewBuilder let row: (Stop) -> Row

    var body: some View {
        if stops.isEmpty {
            ContentUnavailableView {
                Label(emptyTitle, systemImage: "magnifyingglass")
            } description: {
                Text(emptyDescription)
            }
        } else {
            recentsList
        }
    }

    private var recentsList: some View {
        List {
            RecentStopsSection(stops: stops, onAction: onAction, row: row)
        }
        .listSectionSpacing(.compact)
        .accessibilityIdentifier(AccessibilityID.RecentStops.list)
    }
}


struct RecentStopsSection<Stop: Identifiable, Row: View>: View {

    enum Action {
        case remove(Stop)
        case clearAll
    }

    let stops: [Stop]
    let onAction: (Action) -> Void
    @ViewBuilder let row: (Stop) -> Row

    var body: some View {
        Section {
            ForEach(stops) { stop in
                row(stop)
                    .swipeToRemove {
                        onAction(.remove(stop))
                    }
            }
        } header: {
            HStack {
                LineGroupSectionHeader(title: .searchRecentSectionTitle, imageName: "clock")
                Spacer()
                SectionHeaderButton(title: .searchRecentClearButtonTitle) {
                    withAnimation { onAction(.clearAll) }
                }
            }
            .secondarySectionHeaderStyle()
        }
        .lineGroupListRowStyle()
    }
}
