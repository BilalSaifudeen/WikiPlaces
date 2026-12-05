import Foundation

/// Suggests places while the user types, and looks up the coordinates of the one they pick.
///
/// One instance per search screen: it remembers the current query and the latest suggestions.
protocol PlaceSearchService: AnyObject {
    /// The suggestions for the latest query passed to `search(_:)`, each time they change. The stream ends when the
    /// task iterating it is cancelled, and the search stops with it.
    func suggestions() -> AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>>

    /// Starts searching for `query`; results arrive in `suggestions()`.
    func search(_ query: String)

    /// The coordinates of `suggestion`, one of the suggestions delivered by `suggestions()`.
    func coordinate(for suggestion: PlaceSuggestion) async throws(PlaceSearchError) -> Coordinate
}
