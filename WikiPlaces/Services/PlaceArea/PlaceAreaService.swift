import Foundation

/// Finds what Apple knows about the place at a coordinate (landmark, city, country) for the list's rows.
nonisolated protocol PlaceAreaService: Sendable {
    /// The place's area, or `nil` when it isn't known: nothing was found, the lookup failed (e.g. offline), or the
    /// task was cancelled. The list then shows the coordinate instead, so there is nothing more to tell the caller.
    func area(at coordinate: Coordinate) async -> PlaceArea?
}
