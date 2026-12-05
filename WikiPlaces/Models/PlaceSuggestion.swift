import Foundation

/// A place, address or landmark suggested while the user types a search.
///
/// Our own type instead of MapKit's `MKLocalSearchCompletion`, so view models, views and tests never touch MapKit.
nonisolated struct PlaceSuggestion: Identifiable, Hashable, Sendable {
    /// e.g. "Amsterdam".
    let title: String
    /// e.g. "North Holland, Netherlands". Can be empty.
    let subtitle: String
    /// The parts of `title` that match what the user typed, in UTF-16 offsets (as MapKit reports them).
    let titleHighlights: [NSRange]

    init(title: String, subtitle: String, titleHighlights: [NSRange] = []) {
        self.title = title
        self.subtitle = subtitle
        self.titleHighlights = titleHighlights
    }

    /// Suggestions have no id of their own; title and subtitle identify them within one list of results.
    var id: String { "\(title)\n\(subtitle)" }
}
