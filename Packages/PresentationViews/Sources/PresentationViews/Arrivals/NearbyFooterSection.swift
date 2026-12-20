import SwiftUI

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
        .listSectionSpacing(0)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(.init(top: 12, leading: 0, bottom: 12, trailing: 0))
    }
}
