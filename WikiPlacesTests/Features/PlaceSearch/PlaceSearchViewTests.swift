import SwiftUI
import Testing

@testable import WikiPlaces

/// One snapshot set per state of the design. The view model starts in that state; its service never answers, so
/// nothing changes while the snapshot is taken. Keyboard focus isn't part of a view snapshot, so no keyboard shows.
@Suite(.timeLimit(.minutes(1)))
struct PlaceSearchViewTests {
    @Test func empty() {
        assertScreenSnapshots(of: screen(state: .idle))
    }

    @Test func searching() {
        assertScreenSnapshots(of: screen(state: .searching, query: "Amst"))
    }

    @Test func suggestions() {
        assertScreenSnapshots(of: screen(state: .suggestions(SuggestionFixtures.all), query: "Amst"))
    }

    @Test func selected() {
        assertScreenSnapshots(
            of: screen(
                state: .suggestions(SuggestionFixtures.all),
                query: "Amsterdam",
                selection: SuggestionFixtures.amsterdam
            )
        )
    }

    @Test func opening() async {
        let service = PlaceSearchServiceMock()
        let viewModel = PlaceSearchViewModel(
            service: service,
            wikipediaService: WikipediaServiceMock(),
            onClose: {},
            state: .suggestions(SuggestionFixtures.all),
            query: "Amsterdam",
            selection: SuggestionFixtures.amsterdam
        )
        // Start opening and take the snapshot while it waits for the coordinates.
        let task = Task { await viewModel.openSelection() }
        await service.waitForCoordinateCall()

        assertScreenSnapshots(of: PlaceSearchView(viewModel: viewModel))

        task.cancel()
        await task.value
    }

    @Test func noResults() {
        assertScreenSnapshots(of: screen(state: .noResults(query: "xqzt"), query: "xqzt"))
    }

    @Test func failed() {
        assertScreenSnapshots(
            of: screen(
                state: .failed(message: "The search service couldn’t be reached. Check your internet connection."),
                query: "Amst"
            )
        )
    }

    private func screen(state: PlaceSearchViewState, query: String = "", selection: PlaceSuggestion? = nil)
        -> some View
    {
        PlaceSearchView(
            viewModel: PlaceSearchViewModel(
                service: PlaceSearchServiceMock(),
                wikipediaService: WikipediaServiceMock(),
                onClose: {},
                state: state,
                query: query,
                selection: selection
            )
        )
    }
}
