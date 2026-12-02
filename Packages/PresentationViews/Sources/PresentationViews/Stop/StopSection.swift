import SwiftUI

/// A titled block on a Station or Stop screen.
struct StopSection<Content: View, Header: View>: View {
    var cardBackground = true
    @ViewBuilder let content: () -> Content
    @ViewBuilder let header: () -> Header

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            header()
                .secondarySectionHeaderStyle()
                .padding(.horizontal, 32)
            Group {
                if cardBackground {
                    content()
                        .cardStyle()
                } else {
                    content()
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

extension StopSection where Header == EmptyView {
    init(cardBackground: Bool = true, @ViewBuilder content: @escaping () -> Content) {
        self.init(cardBackground: cardBackground, content: content, header: { EmptyView() })
    }
}
