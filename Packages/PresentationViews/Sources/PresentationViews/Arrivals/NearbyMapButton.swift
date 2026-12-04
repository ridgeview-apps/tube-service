import SwiftUI

/// Opens the full map, as a section of its own under the Nearby card. Scrolls the small map into view first, so the full
/// map zooms in from it.
struct NearbyMapButton<MapID: Hashable>: View {

    let title: LocalizedStringResource
    let mapID: MapID
    let scrollProxy: ScrollViewProxy
    let onOpenMap: () -> Void

    private static var mapScrollDuration: Duration { .seconds(0.35) }

    var body: some View {
        NearbyFooterSection {
            Button(action: openMap) {
                Label(title, systemImage: "mappin.and.ellipse")
            }
        }
    }

    private func openMap() {
        withAnimation {
            scrollProxy.scrollTo(mapID)
        }
        // withAnimation's completion fires before a List's scroll finishes, so wait for it instead
        Task {
            try? await Task.sleep(for: Self.mapScrollDuration)
            onOpenMap()
        }
    }
}
