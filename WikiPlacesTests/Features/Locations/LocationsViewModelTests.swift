import Foundation
import Testing

@testable import WikiPlaces

/// Main actor, like the view model (the test target's default isolation), so the tests read `state` directly.
@Suite(.timeLimit(.minutes(1)))
struct LocationsViewModelTests {
    private let amsterdam = LocationFixtures.all[0]

    // MARK: Loading

    @Test func showsTheLoadedLocations() async {
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.success(LocationFixtures.all)), wikipediaService: WikipediaServiceMock())

        await viewModel.load()

        #expect(viewModel.state == .loaded(LocationFixtures.all))
    }

    @Test func showsEmptyWhenThereAreNoLocations() async {
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.success([])), wikipediaService: WikipediaServiceMock())

        await viewModel.load()

        #expect(viewModel.state == .empty)
    }

    @Test func showsLoadingWhileWaiting() async {
        let service = LocationsServiceMock(.pending)
        let viewModel = LocationsViewModel(service: service, wikipediaService: WikipediaServiceMock())

        // The task inherits the main actor. It runs until `load()` suspends in the service; `waitForCall()` waits
        // for exactly that point, so checking `state` afterwards isn't a race.
        let task = Task { await viewModel.load() }
        await service.waitForCall()
        #expect(viewModel.state == .loading)

        service.answer(with: .success(LocationFixtures.all))
        await task.value
        #expect(viewModel.state == .loaded(LocationFixtures.all))
    }

    @Test(arguments: [
        (
            APIError.transport(URLError(.notConnectedToInternet)),
            "You’re offline. Check your internet connection and try again."
        ),
        (APIError.transport(URLError(.timedOut)), "The places server couldn’t be reached. Try again in a moment."),
        (APIError.transport(URLError(.badURL)), "Something went wrong while loading places. Try again later."),
        (APIError.badStatus(500), "Something went wrong while loading places. Try again later."),
        (APIError.decoding("broken"), "Something went wrong while loading places. Try again later."),
    ])
    func showsAMessageForEachError(error: APIError, message: String) async {
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.failure(error)), wikipediaService: WikipediaServiceMock())

        await viewModel.load()

        #expect(viewModel.state == .failed(message: message))
    }

    @Test func cancellingTheLoadLeavesTheScreenAsItWas() async {
        let service = LocationsServiceMock(.pending)
        let viewModel = LocationsViewModel(service: service, wikipediaService: WikipediaServiceMock())

        let task = Task { await viewModel.load() }
        await service.waitForCall()
        // What SwiftUI does to `.task` when the view disappears.
        task.cancel()
        await task.value

        #expect(viewModel.state == .idle)
    }

    @Test func tryAgainAfterAFailureLoadsAgain() async {
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.failure(.badStatus(500)), .success(LocationFixtures.all)),
            wikipediaService: WikipediaServiceMock())

        await viewModel.load()
        await viewModel.load()

        #expect(viewModel.state == .loaded(LocationFixtures.all))
    }

    @Test func loadsOnlyTheFirstTimeTheScreenAppears() async {
        // A second load would fail, so a `loaded` state proves it didn't happen.
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.success(LocationFixtures.all), .failure(.badStatus(500))),
            wikipediaService: WikipediaServiceMock())

        await viewModel.loadIfNeeded()
        await viewModel.loadIfNeeded()

        #expect(viewModel.state == .loaded(LocationFixtures.all))
    }

    // MARK: Refreshing

    @Test func refreshReplacesTheList() async {
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.success(LocationFixtures.all)), wikipediaService: WikipediaServiceMock(),
            state: .loaded([amsterdam]))

        await viewModel.refresh()

        #expect(viewModel.state == .loaded(LocationFixtures.all))
        #expect(viewModel.refreshFailureMessage == nil)
    }

    @Test func refreshKeepsTheListOnScreenWhileWaiting() async {
        let service = LocationsServiceMock(.pending)
        let viewModel = LocationsViewModel(
            service: service, wikipediaService: WikipediaServiceMock(), state: .loaded([amsterdam]))

        let task = Task { await viewModel.refresh() }
        await service.waitForCall()
        #expect(viewModel.state == .loaded([amsterdam]))

        service.answer(with: .success([]))
        await task.value
        #expect(viewModel.state == .empty)
    }

    @Test func failedRefreshKeepsTheListAndReportsTheError() async {
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.failure(.transport(URLError(.notConnectedToInternet)))),
            wikipediaService: WikipediaServiceMock(),
            state: .loaded([amsterdam]))

        await viewModel.refresh()

        #expect(viewModel.state == .loaded([amsterdam]))
        #expect(viewModel.refreshFailureMessage == "You’re offline. Check your internet connection and try again.")
    }

    @Test func cancelledRefreshChangesNothing() async {
        let service = LocationsServiceMock(.pending)
        let viewModel = LocationsViewModel(
            service: service, wikipediaService: WikipediaServiceMock(), state: .loaded([amsterdam]))

        let task = Task { await viewModel.refresh() }
        await service.waitForCall()
        task.cancel()
        await task.value

        #expect(viewModel.state == .loaded([amsterdam]))
        #expect(viewModel.refreshFailureMessage == nil)
    }

    // MARK: Opening in Wikipedia

    @Test func opensTheLocationInWikipedia() async {
        let wikipedia = WikipediaServiceMock(opens: true)
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.pending), wikipediaService: wikipedia, state: .loaded([amsterdam]))

        await viewModel.open(amsterdam)

        #expect(wikipedia.openedCoordinates == [amsterdam.coordinate])
        #expect(!viewModel.isWikipediaUnavailable)
    }

    @Test func reportsWhenWikipediaIsUnavailable() async {
        let viewModel = LocationsViewModel(
            service: LocationsServiceMock(.pending), wikipediaService: WikipediaServiceMock(opens: false),
            state: .loaded([amsterdam]))

        await viewModel.open(amsterdam)

        #expect(viewModel.isWikipediaUnavailable)
        #expect(viewModel.state == .loaded([amsterdam]))
    }
}
