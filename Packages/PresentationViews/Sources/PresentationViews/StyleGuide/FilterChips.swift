import SwiftUI

struct FilterChipButtonStyle: ButtonStyle {
    let isSelected: Bool

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .lineLimit(1)
            .font(.subheadline)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            // Swapping between `.glass` and `.glassProminent` would change the button's type on selection, losing its
            // identity and animation, so both states share one `glassEffect` and differ only in tint
            .glassEffectOrMaterial(tint: isSelected ? .accentColor : nil, isInteractive: true, in: .capsule)
            .contentShape(Capsule())
            .opacity(isEnabled ? 1 : 0.5)
    }
}

extension ButtonStyle where Self == FilterChipButtonStyle {
    static func filterChip(isSelected: Bool) -> FilterChipButtonStyle {
        FilterChipButtonStyle(isSelected: isSelected)
    }
}

struct FilterChipRow<ChipID: Hashable, Content: View>: View {
    enum Backing {
        /// Fades out content that scrolls under the chips, for content on the screen's background, e.g. white cards.
        case scrollEdgeFade
        /// For a row that scrolls with the page, so nothing passes behind it.
        case none
    }

    /// The selected chip, scrolled into view when the row appears and whenever it changes, e.g. a remembered or tapped
    /// chip that would be partly off screen.
    var selectedID: ChipID?
    var backing: Backing = .scrollEdgeFade
    @ViewBuilder let content: Content

    // A pinned header can be rebuilt while the page scrolls, so this stops it snapping back after a manual scroll
    @State private var hasScrolledToInitialID = false
    @State private var fadedEdges: HorizontalEdge.Set = []

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                // No `GlassEffectContainer`: the chips never morph together, and it clips overlays that sit
                // outside the glass, such as the Station chips' disruption badge
                HStack(spacing: 8) {
                    content
                }
                .padding(.horizontal, 16)
                // Room for the glass's edge highlight and shadow, which the scroll view would otherwise clip
                .padding(.vertical, 10)
            }
            .scrollIndicators(.hidden)
            // Not `ScrollPosition`: its initial position isn't applied to this row, so it starts at the first chip
            .onAppear {
                guard !hasScrolledToInitialID, let selectedID else { return }
                hasScrolledToInitialID = true
                proxy.scrollTo(selectedID, anchor: .center)
            }
            .onChange(of: selectedID) { _, selectedID in
                guard let selectedID else { return }
                withAnimation(.snappy) { proxy.scrollTo(selectedID, anchor: .center) }
            }
            .onScrollGeometryChange(for: HorizontalEdge.Set.self) { geometry in
                var edges: HorizontalEdge.Set = []
                // A point of slack, so rounding at either end doesn't leave a fade showing
                if geometry.contentOffset.x > 1 {
                    edges.insert(.leading)
                }
                if geometry.contentOffset.x + geometry.containerSize.width < geometry.contentSize.width - 1 {
                    edges.insert(.trailing)
                }
                return edges
            } action: { _, edges in
                withAnimation(.easeOut(duration: 0.2)) { fadedEdges = edges }
            }
        }
        .mask {
            HStack(spacing: 0) {
                EdgeFade(edge: .leading, isVisible: fadedEdges.contains(.leading))
                Rectangle()
                EdgeFade(edge: .trailing, isVisible: fadedEdges.contains(.trailing))
            }
        }
        .background {
            switch backing {
            case .scrollEdgeFade: scrollEdgeFade
            case .none: EmptyView()
            }
        }
    }

    // Our own version of the system's scroll edge effect, which only comes with `safeAreaBar`: a bar there broke the
    // chips' horizontal scroll view after navigating back.
    private var scrollEdgeFade: some View {
        LinearGradient(
            stops: [
                .init(color: .defaultBackground, location: 0),
                .init(color: .defaultBackground, location: 0.5),
                .init(color: .defaultBackground.opacity(0), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .padding(.bottom, -16)
        .allowsHitTesting(false)
    }
}

extension FilterChipRow where ChipID == Never {
    init(@ViewBuilder content: () -> Content) {
        self.selectedID = nil
        self.content = content()
    }
}

private struct EdgeFade: View {
    let edge: HorizontalEdge
    let isVisible: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.clear, .black],
                startPoint: edge == .leading ? .leading : .trailing,
                endPoint: edge == .leading ? .trailing : .leading
            )
            // Covering the gradient, rather than swapping its colours, so the fade animates in and out
            Rectangle()
                .opacity(isVisible ? 0 : 1)
        }
        .frame(width: 20)
    }
}
