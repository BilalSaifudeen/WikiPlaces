import Testing

@testable import WikiPlaces

struct AppRouterTests {
    private let wikipedia = WikipediaServiceMock()

    private func makeRouter(locations: LocationsServiceMock = LocationsServiceMock(.pending)) -> AppRouter {
        AppRouter(
            dependencies: AppDependencies(
                locationsService: locations,
                wikipediaService: wikipedia,
                placeAreaService: PlaceAreaServiceMock(),
                makePlaceSearchService: { PlaceSearchServiceMock() }
            )
        )
    }

    @Test func buildsTheLocationsScreenWithTheGivenService() async {
        let router = makeRouter(locations: LocationsServiceMock(.success([])))

        await router.locationsViewModel.load()

        #expect(router.locationsViewModel.state == .empty)
    }

    @Test func startsWithoutASheet() {
        #expect(makeRouter().sheet == nil)
    }

    @Test func presentsAFreshSearch() throws {
        let router = makeRouter()

        router.presentPlaceSearch()

        let sheet = try #require(router.sheet)
        guard case .placeSearch(let viewModel) = sheet else {
            Issue.record("Expected the place search sheet")
            return
        }
        #expect(sheet.id == "placeSearch")
        #expect(viewModel.state == .idle)
    }

    @Test func theSearchClosesItsSheet() throws {
        let router = makeRouter()
        router.presentPlaceSearch()
        guard case .placeSearch(let viewModel) = try #require(router.sheet) else {
            Issue.record("Expected the place search sheet")
            return
        }

        viewModel.close()

        #expect(router.sheet == nil)
    }
}
