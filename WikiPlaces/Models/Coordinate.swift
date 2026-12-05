import Foundation

/// A point on Earth in decimal degrees.
///
/// Our own type instead of `CLLocationCoordinate2D`: it keeps `Models/` free of CoreLocation, and it is `Hashable`,
/// which tests and SwiftUI lists need.
nonisolated struct Coordinate: Hashable, Sendable {
    let latitude: Double
    let longitude: Double

    /// Returns `nil` unless latitude is in -90...90 and longitude in -180...180 (which also rules out NaN).
    init?(latitude: Double, longitude: Double) {
        guard (-90.0...90.0).contains(latitude), (-180.0...180.0).contains(longitude) else { return nil }
        self.latitude = latitude
        self.longitude = longitude
    }
}
