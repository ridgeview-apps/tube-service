import SwiftUI

extension SearchFieldPlacement {
    // On iPhone the automatic placement can hide the field until you scroll
    static func alwaysVisible(in horizontalSizeClass: UserInterfaceSizeClass?) -> SearchFieldPlacement {
        horizontalSizeClass == .compact ? .navigationBarDrawer(displayMode: .always) : .automatic
    }
}
