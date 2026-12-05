import Foundation

/// What Apple knows about the place at a coordinate, for the list's titles and subtitles. Each part may be missing.
nonisolated struct PlaceArea: Hashable, Sendable {
    /// A landmark at the coordinate, such as "Rijksmuseum" or a park. Most coordinates have none.
    let landmark: String?
    let city: String?
    /// The country, or the ocean or lake for a point at sea.
    let region: String?

    /// `nil` when all parts are missing: there is nothing to show.
    init?(landmark: String?, city: String?, region: String?) {
        guard landmark != nil || city != nil || region != nil else { return nil }
        self.landmark = landmark
        self.city = city
        self.region = region
    }
}
