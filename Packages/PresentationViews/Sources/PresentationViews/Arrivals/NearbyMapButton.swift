import SwiftUI

/// Opens the full map, as a section of its own under the Nearby card.
struct NearbyMapButton: View {

    let onTap: () -> Void

    var body: some View {
        NearbyFooterSection {
            Button(action: onTap) {
                Label(.nearbyShowOnMapButtonTitle, systemImage: "mappin.and.ellipse")
            }
        }
    }
}
