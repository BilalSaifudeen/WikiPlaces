import Foundation
import Observation

/// Builds the screens' view models from `AppDependencies` and holds the presented sheet.
/// Nothing is pushed yet, so there is no navigation path.
@Observable
final class AppRouter {
    /// A screen shown as a sheet, with its view model.
    enum Sheet: Identifiable {
        case placeSearch(PlaceSearchViewModel)

        var id: String {
            switch self {
            case .placeSearch: "placeSearch"
            }
        }
    }

    let locationsViewModel: LocationsViewModel
    /// The sheet on screen, if any. SwiftUI sets it to `nil` when the user swipes the sheet down.
    var sheet: Sheet?

    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        locationsViewModel = LocationsViewModel(
            service: dependencies.locationsService,
            wikipediaService: dependencies.wikipediaService,
            areaService: dependencies.placeAreaService
        )
    }

    /// Opens the search screen, with a fresh search.
    func presentPlaceSearch() {
        let viewModel = PlaceSearchViewModel(
            service: dependencies.makePlaceSearchService(),
            wikipediaService: dependencies.wikipediaService,
            onClose: { [weak self] in self?.sheet = nil }
        )
        sheet = .placeSearch(viewModel)
    }
}
