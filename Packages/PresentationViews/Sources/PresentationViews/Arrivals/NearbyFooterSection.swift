import SwiftUI

/// A centred button in a section of its own under the Nearby card.
struct NearbyFooterSection<Content: View>: View {

    @ViewBuilder let content: Content

    var body: some View {
        Section {
            HStack {
                Spacer()
                content
                    .buttonStyle(.borderless)
                    .font(.subheadline)
                    .labelIconToTitleSpacingOrStyle(6)
                Spacer()
            }
        }
        // Keeps the button against the Nearby card, rather than a section's distance away
        .listSectionSpacing(0)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(.init(top: 12, leading: 0, bottom: 12, trailing: 0))
    }
}
