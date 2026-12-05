import Foundation
import Observation

/// Builds the screens' view models from `AppDependencies`.
/// Nothing is pushed yet, so there is no navigation path; the custom place sheet arrives with that screen.
@Observable
final class AppRouter {
    let locationsViewModel: LocationsViewModel

    init(dependencies: AppDependencies) {
        locationsViewModel = LocationsViewModel(
            service: dependencies.locationsService,
            wikipediaService: dependencies.wikipediaService
        )
    }
}
