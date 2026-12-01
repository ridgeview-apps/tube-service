import SwiftUI

struct RecentStopsList<Stop: Identifiable, Row: View>: View {

    enum Action {
        case remove(Stop)
        case clearAll
    }

    let stops: [Stop]
    let onAction: (Action) -> Void
    @ViewBuilder let row: (Stop) -> Row

    var body: some View {
        List {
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
        .listSectionSpacing(.compact)
    }
}
