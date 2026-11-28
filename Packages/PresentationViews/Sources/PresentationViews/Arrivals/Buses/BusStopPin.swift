import MapKit
import Models
import SwiftUI

struct BusStopPin: MapContent {
    let stop: BusStop
    var isSelected = false

    var body: some MapContent {
        Annotation(stop.name, coordinate: stop.location.toCLLocation().coordinate, anchor: .center) {
            BusStopTile(letter: stop.letter, size: 24)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .scaleEffect(isSelected ? 1.4 : 1)
                .animation(.snappy, value: isSelected)
        }
        .annotationTitles(.hidden)
    }
}
