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

    /// On a wide screen the list and the search button stay at a readable width, centred.
    ///
    /// The list is loaded and every area found before the snapshot, so the rows' own lookups find nothing left to do
    /// and the image can't change while it is taken.
    @Test func keepsAReadableWidthOnIPad() async {
        let locations = LocationFixtures.all
        let router = AppRouter(
            dependencies: AppDependencies(
                locationsService: LocationsServiceMock(.success(locations)), wikipediaService: WikipediaServiceMock(),
                placeAreaService: PlaceAreaServiceMock([
                    locations[0].coordinate: PlaceArea(landmark: nil, city: "Amsterdam", region: "Netherlands"),
                    locations[1].coordinate: PlaceArea(landmark: nil, city: nil, region: "India"),
                    locations[2].coordinate: PlaceArea(
                        landmark: "Springvandsplænen", city: "Frederiksberg", region: "Denmark"),
                    locations[3].coordinate: PlaceArea(
                        landmark: "Parque de la Casa de Campo", city: "Madrid", region: "Spain"),
                ]),
                makePlaceSearchService: { PlaceSearchServiceMock() }))
        await router.locationsViewModel.load()
        for location in locations {
            await router.locationsViewModel.loadArea(for: location)
        }

        assertScreenSnapshots(of: AppView(router: router), size: SnapshotDevice.iPadLandscape)
    }
}
