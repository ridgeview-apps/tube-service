import Shared
import SwiftUI

public struct StopInfoButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.init(title: .stationInfoTitle, action: action)
    }

    public init(title: LocalizedStringResource, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Label {
                Text(title)
            } icon: {
                Image(systemName: "info.circle")
            }
        }
        .accessibilityIdentifier(AccessibilityID.StopInfoButton.button)
    }
}
