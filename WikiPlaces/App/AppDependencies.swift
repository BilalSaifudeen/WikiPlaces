import Foundation

/// Composition root: the live implementations, created once at launch.
/// Tests don't use `live()`; they pass mocks to `init`.
struct AppDependencies {
    let locationsService: any LocationsService

    static func live() -> AppDependencies {
        let client = URLSessionAPIClient(baseURL: URL(string: "https://raw.githubusercontent.com")!)
        return AppDependencies(locationsService: LiveLocationsService(client: client))
    }
}
