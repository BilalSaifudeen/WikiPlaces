import Testing

@testable import WikiPlaces

struct AppDependenciesTests {
    /// Creating the live dependencies makes no request; only calling the service would.
    @Test func liveUsesTheLiveServices() {
        let dependencies = AppDependencies.live()

        #expect(dependencies.locationsService is LiveLocationsService)
        #expect(dependencies.wikipediaService is LiveWikipediaService)
        #expect(dependencies.placeAreaService is GeocoderPlaceAreaService)
    }
}
