import Foundation

/// What the search screen shows below the search field. The view has UI for every case.
enum PlaceSearchViewState: Equatable {
    /// The field is empty: a hint explains what to search for.
    case idle
    /// Waiting for the first suggestions of a query.
    case searching
    /// The latest suggestions; one of them may be selected.
    case suggestions([PlaceSuggestion])
    case noResults(query: String)
    case failed(message: String)
}
