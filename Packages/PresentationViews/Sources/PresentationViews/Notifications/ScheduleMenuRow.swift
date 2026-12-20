import SwiftUI

struct ScheduleMenuRow<MenuItems: View>: View {
    let title: LocalizedStringResource
    let value: String
    /// Secondary text under the value, e.g. the times of a time slot.
    var detail: String?
    @ViewBuilder let menuItems: () -> MenuItems

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout =
            isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))

        layout {
            Text(title)
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: isStacked ? .leading : .trailing, spacing: 0) {
                Menu {
                    menuItems()
                } label: {
                    valueLabel
                        .padding(.leading, isStacked ? 0 : 24)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(Text(title))
                .accessibilityValue([value, detail].compactMap { $0 }.joined(separator: ", "))

                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(isStacked ? .leading : .trailing)
                        .padding(.top, isStacked ? 0 : -10)
                        .padding(.bottom, 4)
                        .accessibilityHidden(true)
                }
            }
            .layoutPriority(1)
        }
    }

    private var valueLabel: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(value)
                .multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .leading : .trailing)
            Image(systemName: "chevron.up.chevron.down")
                .font(.caption.weight(.semibold))
        }
        .font(.subheadline)
        .foregroundStyle(Color.accentColor)
    }
}
