import SwiftUI

// Stand-ins for iOS 26 APIs while iOS 18 is still supported: each uses the iOS 26 API where it can.

public extension View {

    @ViewBuilder
    func glassEffectOrMaterial(
        tint: Color? = nil,
        isInteractive: Bool = false,
        in shape: some Shape = .capsule
    ) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.tint(tint).interactive(isInteractive), in: shape)
        } else {
            background {
                shape
                    .fill(tint.map(AnyShapeStyle.init) ?? AnyShapeStyle(.regularMaterial))
                    // Material alone vanishes against a plain light background, where glass still shows its shadow
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            }
        }
    }

    @ViewBuilder
    func safeAreaBarOrInset(edge: VerticalEdge, @ViewBuilder content: () -> some View) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: edge, content: content)
        } else {
            // Without the bar's scroll edge effect, content scrolling behind would show through
            safeAreaInset(edge: edge) {
                content().background(.bar)
            }
        }
    }

    @ViewBuilder
    func navigationSubtitleIfAvailable(_ subtitle: String) -> some View {
        if #available(iOS 26, *) {
            navigationSubtitle(subtitle)
        } else {
            self
        }
    }

    @ViewBuilder
    func labelIconToTitleSpacingOrStyle(_ spacing: CGFloat) -> some View {
        if #available(iOS 26, *) {
            labelIconToTitleSpacing(spacing)
        } else {
            labelStyle(SpacedLabelStyle(spacing: spacing))
        }
    }
}

private struct SpacedLabelStyle: LabelStyle {
    let spacing: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: spacing) {
            configuration.icon
            configuration.title
        }
    }
}

public struct CancelButton: View {
    let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, *) {
            Button(role: .cancel, action: action)
        } else {
            Button(.globalCancel, role: .cancel, action: action)
        }
    }
}

public struct ConfirmButton: View {
    let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, *) {
            Button(role: .confirm, action: action)
        } else {
            Button(.globalDone, action: action)
                .fontWeight(.semibold)
        }
    }
}

public struct CloseButton: View {
    let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        if #available(iOS 26, *) {
            Button(role: .close, action: action)
        } else {
            Button(action: action) {
                Label {
                    Text(.globalClose)
                } icon: {
                    Image(systemName: "xmark")
                }
            }
        }
    }
}
