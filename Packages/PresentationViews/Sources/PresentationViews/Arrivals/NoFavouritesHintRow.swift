import SwiftUI

struct NoFavouritesHintRow: View {

    let subtitle: LocalizedStringResource
    let onFind: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.arrivalsNoFavouritesTitle)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(.arrivalsNoFavouritesButtonTitle, action: onFind)
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
        }
        .frame(minHeight: 52)
    }
}
