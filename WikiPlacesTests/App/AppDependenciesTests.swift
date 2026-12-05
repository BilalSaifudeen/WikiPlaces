import Testing

@testable import WikiPlaces

struct AppDependenciesTests {
    /// Creating the live dependencies makes no request; only calling the service would.
    @Test func liveUsesTheLiveLocationsService() {
        #expect(AppDependencies.live().locationsService is LiveLocationsService)
    }
}
