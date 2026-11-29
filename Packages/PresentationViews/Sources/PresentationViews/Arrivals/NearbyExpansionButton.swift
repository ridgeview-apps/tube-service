import SwiftUI

/// Shows all or fewer nearby stops, as a section of its own under the Nearby card.
struct NearbyExpansionButton: View {

    @Binding var isExpanded: Bool

    var body: some View {
        NearbyFooterSection {
            ExpansionInfoButton(
                titleState: .init(collapsed: .nearbyShowAllButtonTitle, expanded: .nearbyShowLessButtonTitle),
                isExpanded: $isExpanded
            )
        }
    }
}
