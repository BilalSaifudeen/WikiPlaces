import Foundation

/// A place the user can open in Wikipedia.
nonisolated struct Location: Identifiable, Hashable, Sendable {
    /// `nil` when the source has no name; the list shows the coordinate instead.
    let name: String?
    let coordinate: Coordinate

    /// The JSON has no id, so a location is identified by its content (name and coordinate). The id stays the same
    /// across reloads, so SwiftUI only redraws rows that actually changed.
    var id: Self { self }
}
