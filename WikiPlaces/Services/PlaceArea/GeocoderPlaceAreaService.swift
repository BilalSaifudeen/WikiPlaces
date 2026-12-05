import CoreLocation
import Foundation

/// `PlaceAreaService` backed by `CLGeocoder`, which asks Apple's servers. Works on iOS 17 and later; Apple deprecated
/// it in iOS 26 in favour of `MKReverseGeocodingRequest`, which our iOS 17 minimum can't use yet.
///
/// A `nonisolated` struct with no state, like the other services. Its `async` method is `nonisolated(nonsending)` (the
/// approachable concurrency default): it runs on the caller's actor, so the geocoder and its non-`Sendable` placemarks
/// never cross actors. The lookup itself happens in Apple's servers; the caller only waits.
nonisolated struct GeocoderPlaceAreaService: PlaceAreaService {
    /// Sends a reverse-geocoding request and returns the placemarks found, best match first.
    typealias Lookup = @Sendable (CLLocation) async throws -> [any AreaPlacemark]

    /// The live lookup. A new geocoder per request: one geocoder handles only one request at a time, and rows ask
    /// independently.
    static let geocoderLookup: Lookup = { location in
        try await CLGeocoder().reverseGeocodeLocation(location)
    }

    private let lookup: Lookup

    /// - Parameter lookup: Replaced in tests, so the mapping runs offline.
    init(lookup: @escaping Lookup = geocoderLookup) {
        self.lookup = lookup
    }

    func area(at coordinate: Coordinate) async -> PlaceArea? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        // Any failure (offline, nothing found, rate-limited, cancelled) means the area isn't known.
        guard let placemark = try? await lookup(location).first else { return nil }
        return Self.area(of: placemark)
    }

    /// Only the city (`locality`) counts as a city: when it's missing, the region Apple gives instead is often an
    /// abbreviation ("MH" for Maharashtra), so the row falls back to the country.
    static func area(of placemark: any AreaPlacemark) -> PlaceArea? {
        PlaceArea(
            // A landmark such as "Rijksmuseum". `name` isn't used: without a landmark it's a street address.
            landmark: placemark.areasOfInterest?.first,
            city: placemark.locality,
            region: placemark.country ?? placemark.ocean ?? placemark.inlandWater
        )
    }
}

/// The parts of a `CLPlacemark` the service reads, so tests can supply their own: real placemarks only come from the
/// geocoder.
nonisolated protocol AreaPlacemark {
    var areasOfInterest: [String]? { get }
    var locality: String? { get }
    var country: String? { get }
    var ocean: String? { get }
    var inlandWater: String? { get }
}

extension CLPlacemark: AreaPlacemark {}
