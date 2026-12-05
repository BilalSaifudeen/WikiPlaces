import Foundation
import Testing

@testable import WikiPlaces

/// Main actor, like the view model (the test target's default isolation), so the tests read its state directly.
@Suite(.timeLimit(.minutes(1)))
struct PlaceSearchViewModelTests {
    private let service = PlaceSearchServiceMock()
    private let wikipedia = WikipediaServiceMock(opens: true)
    private let closeCounter = CloseCounter()

    private func makeViewModel(wikipedia: WikipediaServiceMock? = nil) -> PlaceSearchViewModel {
        PlaceSearchViewModel(
            service: service,
            wikipediaService: wikipedia ?? self.wikipedia,
            onClose: { [closeCounter] in closeCounter.count += 1 }
        )
    }

    /// Sends `results` and lets the view model handle all of them: the stream ends after them, so
    /// `receiveSuggestions()` returns once they are applied.
    private func deliver(_ results: Result<[PlaceSuggestion], PlaceSearchError>..., to viewModel: PlaceSearchViewModel)
        async
    {
        for result in results { service.send(result) }
        service.finishSuggestions()
        await viewModel.receiveSuggestions()
    }

    // MARK: Searching

    @Test func startsEmpty() {
        let viewModel = makeViewModel()

        #expect(viewModel.state == .idle)
        #expect(viewModel.query.isEmpty)
        #expect(viewModel.selection == nil)
    }

    @Test func typingSearchesAndShowsSearching() {
        let viewModel = makeViewModel()

        viewModel.updateQuery("Amst")

        #expect(service.searches == ["Amst"])
        #expect(viewModel.state == .searching)
    }

    @Test func showsTheSuggestions() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")

        await deliver(.success(SuggestionFixtures.all), to: viewModel)

        #expect(viewModel.state == .suggestions(SuggestionFixtures.all))
    }

    @Test func keepsTheSuggestionsWhileTheNextOnesLoad() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")
        service.send(.success(SuggestionFixtures.all))
        service.send(.success([SuggestionFixtures.amsterdam]))
        service.finishSuggestions()
        await viewModel.receiveSuggestions()

        viewModel.updateQuery("Amster")

        #expect(viewModel.state == .suggestions([SuggestionFixtures.amsterdam]))
        #expect(service.searches == ["Amst", "Amster"])
    }

    @Test func showsNoResults() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("xqzt")

        await deliver(.success([]), to: viewModel)

        #expect(viewModel.state == .noResults(query: "xqzt"))
    }

    @Test(arguments: [
        (PlaceSearchError.offline, "The search service couldn’t be reached. Check your internet connection."),
        (PlaceSearchError.failed, "Something went wrong while searching. Try again later."),
        (PlaceSearchError.notFound, "Something went wrong while searching. Try again later."),
    ])
    func showsAMessageWhenSearchingFails(error: PlaceSearchError, message: String) async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")

        await deliver(.failure(error), to: viewModel)

        #expect(viewModel.state == .failed(message: message))
    }

    @Test func ignoresACancelledSearch() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")

        await deliver(.failure(.cancelled), to: viewModel)

        #expect(viewModel.state == .searching)
    }

    @Test func tryAgainSearchesTheSameQueryAgain() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")
        await deliver(.failure(.offline), to: viewModel)

        viewModel.retry()

        #expect(viewModel.state == .searching)
        #expect(service.searches == ["Amst", "Amst"])
    }

    @Test func clearingTheFieldShowsTheHintWithoutSearching() {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")

        viewModel.updateQuery("")

        #expect(viewModel.state == .idle)
        #expect(service.searches == ["Amst"])
    }

    @Test func onlySpacesCountAsEmpty() {
        let viewModel = makeViewModel()

        viewModel.updateQuery("   ")

        #expect(viewModel.state == .idle)
        #expect(service.searches.isEmpty)
    }

    @Test func ignoresResultsThatArriveAfterTheFieldWasCleared() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")
        viewModel.updateQuery("")

        await deliver(.success(SuggestionFixtures.all), to: viewModel)

        #expect(viewModel.state == .idle)
    }

    @Test func theSameTextDoesNotSearchAgain() {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")

        viewModel.updateQuery("Amst")

        #expect(service.searches == ["Amst"])
    }

    // MARK: Selecting

    @Test func selectingPutsTheNameInTheFieldWithoutSearching() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")
        await deliver(.success(SuggestionFixtures.all), to: viewModel)

        viewModel.select(SuggestionFixtures.amsterdam)

        #expect(viewModel.selection == SuggestionFixtures.amsterdam)
        #expect(viewModel.query == "Amsterdam")
        #expect(viewModel.state == .suggestions(SuggestionFixtures.all))
        #expect(service.searches == ["Amst"])
    }

    @Test func resultsAfterASelectionDoNotReplaceTheList() async {
        let viewModel = PlaceSearchViewModel(
            service: service,
            wikipediaService: wikipedia,
            onClose: {},
            state: .suggestions(SuggestionFixtures.all),
            query: "Amsterdam",
            selection: SuggestionFixtures.amsterdam
        )

        // A late result from MapKit for the text typed before the pick.
        await deliver(.success([SuggestionFixtures.amstelRiver]), to: viewModel)

        #expect(viewModel.state == .suggestions(SuggestionFixtures.all))
        #expect(viewModel.selection == SuggestionFixtures.amsterdam)
    }

    @Test func editingAfterASelectionClearsIt() async {
        let viewModel = makeViewModel()
        viewModel.updateQuery("Amst")
        await deliver(.success(SuggestionFixtures.all), to: viewModel)
        viewModel.select(SuggestionFixtures.amsterdam)

        viewModel.updateQuery("Amsterda")

        #expect(viewModel.selection == nil)
        #expect(service.searches == ["Amst", "Amsterda"])
    }

    // MARK: Opening

    @Test func opensTheSelectedPlaceInWikipediaAndCloses() async {
        let viewModel = makeViewModel()
        viewModel.select(SuggestionFixtures.amsterdam)
        service.answerCoordinate(with: .success(SuggestionFixtures.amsterdamCoordinate))

        await viewModel.openSelection()

        #expect(service.coordinateRequests == [SuggestionFixtures.amsterdam])
        #expect(wikipedia.openedCoordinates == [SuggestionFixtures.amsterdamCoordinate])
        #expect(closeCounter.count == 1)
        #expect(!viewModel.isOpening)
    }

    @Test func isOpeningWhileWaiting() async {
        let viewModel = makeViewModel()
        viewModel.select(SuggestionFixtures.amsterdam)

        // The task inherits the main actor and runs until `openSelection()` waits for the coordinates.
        let task = Task { await viewModel.openSelection() }
        await service.waitForCoordinateCall()
        #expect(viewModel.isOpening)

        service.answerCoordinate(with: .success(SuggestionFixtures.amsterdamCoordinate))
        await task.value
        #expect(!viewModel.isOpening)
    }

    @Test func showsTheAlertWhenWikipediaIsMissingAndStaysOpen() async {
        let viewModel = makeViewModel(wikipedia: WikipediaServiceMock(opens: false))
        viewModel.select(SuggestionFixtures.amsterdam)
        service.answerCoordinate(with: .success(SuggestionFixtures.amsterdamCoordinate))

        await viewModel.openSelection()

        #expect(viewModel.isWikipediaUnavailable)
        #expect(viewModel.selection == SuggestionFixtures.amsterdam)
        #expect(closeCounter.count == 0)
    }

    @Test(arguments: [
        (PlaceSearchError.offline, "You’re offline. Check your internet connection and try again."),
        (PlaceSearchError.notFound, "This place couldn’t be found on the map. Try another result."),
        (PlaceSearchError.failed, "This place couldn’t be found on the map. Try another result."),
    ])
    func showsAMessageWhenTheCoordinatesCantBeFound(error: PlaceSearchError, message: String) async {
        let viewModel = makeViewModel()
        viewModel.select(SuggestionFixtures.amsterdam)
        service.answerCoordinate(with: .failure(error))

        await viewModel.openSelection()

        #expect(viewModel.openFailureMessage == message)
        #expect(wikipedia.openedCoordinates.isEmpty)
        #expect(viewModel.selection == SuggestionFixtures.amsterdam)
        #expect(closeCounter.count == 0)
    }

    @Test func aCancelledLookupShowsNothing() async {
        let viewModel = makeViewModel()
        viewModel.select(SuggestionFixtures.amsterdam)

        let task = Task { await viewModel.openSelection() }
        await service.waitForCoordinateCall()
        task.cancel()
        await task.value

        #expect(viewModel.openFailureMessage == nil)
        #expect(!viewModel.isOpening)
    }

    @Test func openingWithoutASelectionDoesNothing() async {
        let viewModel = makeViewModel()

        await viewModel.openSelection()

        #expect(service.coordinateRequests.isEmpty)
    }

    @Test func cancelCloses() {
        let viewModel = makeViewModel()

        viewModel.close()

        #expect(closeCounter.count == 1)
    }
}

/// Counts how often the view model asked to close the screen.
final class CloseCounter {
    var count = 0
}
