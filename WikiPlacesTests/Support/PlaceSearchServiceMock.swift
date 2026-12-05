import Foundation

@testable import WikiPlaces

/// A `PlaceSearchService` whose suggestions and coordinates the test controls.
///
/// Main actor (the test target's default), like the protocol, so tests read its state directly.
final class PlaceSearchServiceMock: PlaceSearchService {
    /// Every query passed to `search(_:)`, in order.
    private(set) var searches: [String] = []
    /// Every suggestion passed to `coordinate(for:)`, in order.
    private(set) var coordinateRequests: [PlaceSuggestion] = []

    private let suggestionsStream: AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>>
    private let suggestionsContinuation: AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>>.Continuation
    private let coordinateCalls: AsyncStream<Void>
    private let coordinateCallsContinuation: AsyncStream<Void>.Continuation
    private let coordinateAnswers: AsyncStream<Result<Coordinate, PlaceSearchError>>
    private let coordinateAnswersContinuation: AsyncStream<Result<Coordinate, PlaceSearchError>>.Continuation

    init() {
        // Unbounded buffers: a test can send results before the view model starts reading them.
        (suggestionsStream, suggestionsContinuation) = AsyncStream.makeStream()
        (coordinateCalls, coordinateCallsContinuation) = AsyncStream.makeStream()
        (coordinateAnswers, coordinateAnswersContinuation) = AsyncStream.makeStream()
    }

    func suggestions() -> AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>> {
        suggestionsStream
    }

    func search(_ query: String) {
        searches.append(query)
    }

    func coordinate(for suggestion: PlaceSuggestion) async throws(PlaceSearchError) -> Coordinate {
        coordinateRequests.append(suggestion)
        coordinateCallsContinuation.yield()
        // An AsyncStream iterator returns `nil` when its task is cancelled, which ends the loop.
        for await answer in coordinateAnswers {
            return try answer.get()
        }
        throw .cancelled
    }

    /// Delivers suggestions (or a failure), as MapKit would after a search.
    func send(_ result: Result<[PlaceSuggestion], PlaceSearchError>) {
        suggestionsContinuation.yield(result)
    }

    /// Ends the suggestions stream, so `receiveSuggestions()` returns once it has handled everything sent.
    func finishSuggestions() {
        suggestionsContinuation.finish()
    }

    /// Answers `coordinate(for:)`, now or when it is called next.
    func answerCoordinate(with result: Result<Coordinate, PlaceSearchError>) {
        coordinateAnswersContinuation.yield(result)
    }

    /// Waits until `coordinate(for:)` has been called (again).
    func waitForCoordinateCall() async {
        for await _ in coordinateCalls { return }
    }
}

/// Suggestions used across tests.
enum SuggestionFixtures {
    static let amsterdam = PlaceSuggestion(
        title: "Amsterdam",
        subtitle: "North Holland, Netherlands",
        titleHighlights: [NSRange(location: 0, length: 4)]
    )
    static let amstelveen = PlaceSuggestion(
        title: "Amstelveen",
        subtitle: "North Holland, Netherlands",
        titleHighlights: [NSRange(location: 0, length: 4)]
    )
    static let amsterdamCentraal = PlaceSuggestion(
        title: "Amsterdam Centraal",
        subtitle: "Station, Amsterdam",
        titleHighlights: [NSRange(location: 0, length: 4)]
    )
    static let amstelRiver = PlaceSuggestion(
        title: "Amstel River",
        subtitle: "Netherlands",
        titleHighlights: [NSRange(location: 0, length: 4)]
    )
    static let all = [amsterdam, amstelveen, amsterdamCentraal, amstelRiver]
    static let amsterdamCoordinate = Coordinate(latitude: 52.3676, longitude: 4.9041)!
}
