import SwiftUI

/// Problems on the Tube Service Plus store that the store view doesn't report itself.
public enum TubeServicePlusAlert: Equatable {
    case purchaseFailed(errorMessage: String)
    case nothingToRestore
    case restoreFailed(errorMessage: String)
}

extension View {

    /// Explains a purchase or restore that didn't unlock Tube Service Plus. Success needs no alert: the store
    /// dismisses itself once the subscription is active.
    public func tubeServicePlusAlert(_ alert: Binding<TubeServicePlusAlert?>) -> some View {
        self.alert(
            Text(alert.wrappedValue?.title ?? .tubeServicePlusRestoreNothingTitle),
            isPresented: Binding(
                get: { alert.wrappedValue != nil },
                set: { isPresented in
                    if !isPresented { alert.wrappedValue = nil }
                }
            ),
            presenting: alert.wrappedValue
        ) { _ in
            Button(.globalOk, role: .cancel) {}
        } message: { alert in
            switch alert {
            case .nothingToRestore:
                Text(.tubeServicePlusRestoreNothingMessage)
            case .purchaseFailed(let errorMessage), .restoreFailed(let errorMessage):
                Text(verbatim: errorMessage)
            }
        }
    }
}

private extension TubeServicePlusAlert {
    var title: LocalizedStringResource {
        switch self {
        case .purchaseFailed: .tubeServicePlusPurchaseFailedTitle
        case .nothingToRestore: .tubeServicePlusRestoreNothingTitle
        case .restoreFailed: .tubeServicePlusRestoreFailedTitle
        }
    }
}
