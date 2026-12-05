import Foundation

/// Composition root: the live implementations, created once at launch.
/// Tests don't use `live()`; they pass mocks to `init`.
struct AppDependencies {
    let locationsService: any LocationsService
    let wikipediaService: any WikipediaService

    static func live() -> AppDependencies {
        let client = URLSessionAPIClient(baseURL: URL(string: "https://raw.githubusercontent.com")!)
        return AppDependencies(
            locationsService: LiveLocationsService(client: client),
            wikipediaService: LiveWikipediaService(opener: ApplicationURLOpener())
        )
    }
}
