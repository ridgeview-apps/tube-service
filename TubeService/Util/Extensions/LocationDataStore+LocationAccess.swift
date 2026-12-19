import DataStores
import PresentationViews

extension LocationDataStore {

    func locationAccessState(loadingState: LoadingState) -> LocationAccess.State {
        switch authorizationStatus {
        case .notDetermined:
            return .notAsked
        case .restricted, .denied:
            return .denied
        case .authorizedAlways, .authorizedWhenInUse, .authorized:
            return .allowed(loadingState)
        @unknown default:
            return .allowed(loadingState)
        }
    }

    var locationAccess: LocationAccess {
        .init(
            state: locationAccessState(loadingState: currentLocationState.toLoadingState()),
            onRequestPermissions: {
                self.requestLocationAccess()
            }
        )
    }
}

extension LocationDataStore.CurrentLocationState {

    func toLoadingState() -> LoadingState {
        switch self {
        case .idle:
            return .loaded
        case .awaitingPermission, .locating:
            return .loading
        case .failed(let error):
            return .failure(errorMessage: error.toUIErrorMessage())
        }
    }
}
