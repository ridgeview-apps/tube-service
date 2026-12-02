import MapKit
import Models
import SwiftUI

struct StationPin: MapContent {
    let station: Station
    let locale: Locale
    var isSelected = false

    var body: some MapContent {
        Annotation(coordinate: station.location.toCLLocation().coordinate, anchor: .center) {
            StationPinSymbol(isSelected: isSelected)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        } label: {
            Text(station.name)
            Text(station.lineNames(locale: locale))
        }
        .annotationTitles(.visible)
        .annotationSubtitles(.hidden)
    }
}

private struct StationPinSymbol: View {
    let isSelected: Bool

    @ScaledMetric(relativeTo: .subheadline) private var size: CGFloat = 24

    private var displayedSize: CGFloat { isSelected ? size * 1.6 : size }

    private var outlineWidth: CGFloat { isSelected ? displayedSize * 0.08 : 0 }

    var body: some View {
        Image(systemName: "tram.circle.fill")
            .resizable()
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, Color.accentColor)
            .frame(width: displayedSize, height: displayedSize)
            .padding(outlineWidth)
            .background {
                if isSelected {
                    Circle().fill(.white)
                }
            }
            .shadow(color: .black.opacity(isSelected ? 0.3 : 0), radius: 3, y: 1)
            .animation(.snappy, value: isSelected)
    }
}
