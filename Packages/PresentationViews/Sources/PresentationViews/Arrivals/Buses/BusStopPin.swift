import MapKit
import Models
import SwiftUI

struct BusStopPin: MapContent {
    let stop: BusStop
    let locale: Locale
    var isSelected = false
    var isDot = false

    var body: some MapContent {
        Annotation(stop.accessibilityLabel(locale: locale), coordinate: stop.location.toCLLocation().coordinate, anchor: .center) {
            Group {
                if isDot && !isSelected {
                    BusStopDot()
                } else {
                    BusStopTile(letter: stop.letter, size: 24, isOutlined: isSelected)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .shadow(color: .black.opacity(isSelected ? 0.3 : 0), radius: 3, y: 1)
            .scaleEffect(isSelected ? 1.6 : 1)
            .animation(.snappy, value: isSelected)
        }
        .annotationTitles(.hidden)
    }
}

private struct BusStopDot: View {
    @ScaledMetric(relativeTo: .subheadline) private var size: CGFloat = 10
    @ScaledMetric(relativeTo: .subheadline) private var tapTargetSize: CGFloat = 24

    var body: some View {
        Circle()
            .fill(Color.busBadge)
            .stroke(.white, lineWidth: 1.5)
            .frame(width: size, height: size)
            .frame(width: tapTargetSize, height: tapTargetSize)
            .contentShape(.rect)
            .accessibilityHidden(true)
    }
}
