import Testing

@testable import WikiPlaces

struct AppRouterTests {
    @Test func buildsTheLocationsScreenWithTheGivenService() async {
        let router = AppRouter(dependencies: AppDependencies(locationsService: LocationsServiceMock(.success([]))))

        await router.locationsViewModel.load()

        #expect(router.locationsViewModel.state == .empty)
    }
}
