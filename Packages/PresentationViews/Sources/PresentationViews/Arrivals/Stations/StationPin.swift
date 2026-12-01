import MapKit
import Models
import SwiftUI

struct StationPin: MapContent {
    let station: Station
    var isSelected = false

    var body: some MapContent {
        Annotation(station.name, coordinate: station.location.toCLLocation().coordinate, anchor: .center) {
            StationPinSymbol(station: station, isSelected: isSelected)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .annotationTitles(.visible)
    }
}

private struct StationPinSymbol: View {
    let station: Station
    let isSelected: Bool

    @ScaledMetric(relativeTo: .subheadline) private var size: CGFloat = 24
    @Environment(\.locale) private var locale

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
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(station.accessibilityLabel(locale: locale))
    }
}
