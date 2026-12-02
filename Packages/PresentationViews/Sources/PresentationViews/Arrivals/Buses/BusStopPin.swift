import MapKit
import Models
import SwiftUI

struct BusStopPin: MapContent {
    let stop: BusStop
    let locale: Locale
    var isSelected = false

    var body: some MapContent {
        Annotation(stop.accessibilityLabel(locale: locale), coordinate: stop.location.toCLLocation().coordinate, anchor: .center) {
            BusStopTile(letter: stop.letter, size: 24, isOutlined: isSelected)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .shadow(color: .black.opacity(isSelected ? 0.3 : 0), radius: 3, y: 1)
                .scaleEffect(isSelected ? 1.6 : 1)
                .animation(.snappy, value: isSelected)
        }
        .annotationTitles(.hidden)
    }
}
