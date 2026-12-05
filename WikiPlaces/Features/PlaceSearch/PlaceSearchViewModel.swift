import Foundation
import Observation

/// State and actions of the search screen: type a place, pick a suggestion, open it in Wikipedia.
///
/// Main actor (the target default), like the MapKit service it talks to.
@Observable
final class PlaceSearchViewModel {
    private(set) var state: PlaceSearchViewState
    /// The text in the search field. Changed through `updateQuery(_:)`, so every edit starts a search.
    private(set) var query: String
    /// The suggestion the user picked; "Open in Wikipedia" is enabled only when there is one.
    private(set) var selection: PlaceSuggestion?
    /// True while looking up the coordinates and opening Wikipedia.
    private(set) var isOpening = false
    /// Set when the selected place couldn't be opened; the view shows it as an alert.
    var openFailureMessage: String?
    /// Set when Wikipedia couldn't be opened; the view shows it as an alert.
    var isWikipediaUnavailable = false

    private let service: any PlaceSearchService
    private let wikipediaService: any WikipediaService
    private let onClose: () -> Void

    /// `onClose` closes the screen; the router passes it. `state`, `query` and `selection` let previews and snapshot
    /// tests start in a given state.
    init(
        service: any PlaceSearchService,
        wikipediaService: any WikipediaService,
        onClose: @escaping () -> Void,
        state: PlaceSearchViewState = .idle,
        query: String = "",
        selection: PlaceSuggestion? = nil
    ) {
        self.service = service
        self.wikipediaService = wikipediaService
        self.onClose = onClose
        self.state = state
        self.query = query
        self.selection = selection
    }

    /// Receives suggestions until the screen closes. Called from the view's `.task`: when the screen closes, SwiftUI
    /// cancels that task, the `for await` loop ends, and the service stops searching.
    func receiveSuggestions() async {
        for await result in service.suggestions() {
            apply(result)
        }
    }

    /// The user edited the search field.
    func updateQuery(_ newQuery: String) {
        guard newQuery != query else { return }
        query = newQuery
        // Editing after picking a suggestion starts over: the old pick no longer matches the text.
        selection = nil

        guard !newQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            state = .idle
            return
        }
        // Keep the current suggestions on screen while the next ones load; show "Searching…" only when there are none.
        if case .suggestions = state {
        } else {
            state = .searching
        }
        service.search(newQuery)
    }

    /// "Try again" after a failed search.
    func retry() {
        state = .searching
        service.search(query)
    }

    /// The user tapped a suggestion: select it and put its name in the field, without searching again.
    func select(_ suggestion: PlaceSuggestion) {
        selection = suggestion
        query = suggestion.title
    }

    func close() {
        onClose()
    }

    /// "Open in Wikipedia": looks up the selected place's coordinates, opens Wikipedia there, and closes the screen.
    func openSelection() async {
        guard let selection, !isOpening else { return }
        isOpening = true
        defer { isOpening = false }

        do {
            // Two awaits in a row: first MapKit, then iOS opening the other app. The main actor is free during both,
            // so the "Opening…" spinner keeps animating.
            let coordinate = try await service.coordinate(for: selection)
            if await wikipediaService.openPlaces(at: coordinate) {
                onClose()
            } else {
                isWikipediaUnavailable = true
            }
        } catch {
            // `error` is `PlaceSearchError`: typed throws tell the compiler nothing else can arrive here.
            openFailureMessage = Self.openFailureMessage(for: error)
        }
    }

    private func apply(_ result: Result<[PlaceSuggestion], PlaceSearchError>) {
        // Results that arrive after the field was cleared, or after a pick, must not replace what's shown.
        guard state != .idle, selection == nil else { return }
        switch result {
        case .success(let suggestions):
            state = suggestions.isEmpty ? .noResults(query: query) : .suggestions(suggestions)
        case .failure(.cancelled):
            break
        case .failure(let error):
            state = .failed(message: Self.searchFailureMessage(for: error))
        }
    }

    private static func searchFailureMessage(for error: PlaceSearchError) -> String {
        switch error {
        case .offline:
            String(localized: "The search service couldn’t be reached. Check your internet connection.")
        case .notFound, .cancelled, .failed:
            String(localized: "Something went wrong while searching. Try again later.")
        }
    }

    /// `nil` when cancelled: nothing should be shown then.
    private static func openFailureMessage(for error: PlaceSearchError) -> String? {
        switch error {
        case .cancelled:
            nil
        case .offline:
            String(localized: "You’re offline. Check your internet connection and try again.")
        case .notFound, .failed:
            String(localized: "This place couldn’t be found on the map. Try another result.")
        }
    }
}
