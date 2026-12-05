import Testing

@testable import WikiPlaces

struct AppViewTests {
    /// The screen the app opens on: the locations list, loading. The mock never answers, so the image can't change
    /// while it is taken.
    @Test func opensOnTheLocationsList() {
        let router = AppRouter(
            dependencies: AppDependencies(
                locationsService: LocationsServiceMock(.pending), wikipediaService: WikipediaServiceMock(),
                placeAreaService: PlaceAreaServiceMock(),
                makePlaceSearchService: { PlaceSearchServiceMock() }))

        assertScreenSnapshots(of: AppView(router: router))
    }
}
