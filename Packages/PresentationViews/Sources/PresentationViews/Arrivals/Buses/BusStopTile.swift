import SwiftUI

struct BusStopTile: View {
    let letter: String?
    let isOutlined: Bool

    @ScaledMetric private var size: CGFloat

    private var outlineWidth: CGFloat { isOutlined ? size * 0.08 : 0 }

    init(letter: String?, size: CGFloat = 30, isOutlined: Bool = false) {
        self.letter = letter
        self.isOutlined = isOutlined
        self._size = ScaledMetric(wrappedValue: size, relativeTo: .subheadline)
    }

    var body: some View {
        tile
            .padding(outlineWidth)
            .background {
                if isOutlined {
                    RoundedRectangle(cornerRadius: size * 0.25 + outlineWidth, style: .continuous)
                        .fill(.white)
                }
            }
            .accessibilityHidden(true)
    }

    private var tile: some View {
        RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
            .fill(Color.busBadge)
            .frame(width: size, height: size)
            .overlay {
                Group {
                    if let letter {
                        Text(verbatim: letter)
                            .font(.system(size: size * (letter.count > 1 ? 0.4 : 0.55), weight: .bold))
                    } else {
                        Image(systemName: "bus.doubledecker.fill")
                            .font(.system(size: size * 0.5))
                    }
                }
                .foregroundStyle(.white)
            }
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    HStack {
        BusStopTile(letter: "H")
        BusStopTile(letter: "HA")
        BusStopTile(letter: nil)
        BusStopTile(letter: "H", isOutlined: true)
    }
    .padding()
    .background(.gray)
}
