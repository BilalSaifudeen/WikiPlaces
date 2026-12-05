import Foundation

/// Builds links that open the modified Wikipedia app.
///
/// Contract with that app: `wikipedia://places?lat=<latitude>&lon=<longitude>`, in decimal degrees with `.` as the
/// separator. Wikipedia opens its Places tab centred on that point.
nonisolated enum WikipediaDeepLink {
    /// The link that opens Wikipedia's Places tab at `coordinate`.
    static func places(at coordinate: Coordinate) -> URL {
        var components = URLComponents()
        components.scheme = "wikipedia"
        components.host = "places"
        components.queryItems = [
            URLQueryItem(name: "lat", value: degrees(coordinate.latitude)),
            URLQueryItem(name: "lon", value: degrees(coordinate.longitude)),
        ]
        // Scheme, host and query items are always valid, so `url` can't be nil.
        return components.url!
    }

    /// Six decimals (about 11 cm). `String(format:)` without a locale always writes `.` and never switches to
    /// exponent notation (`1e-05`), unlike `Double`'s own description.
    private static func degrees(_ value: Double) -> String {
        String(format: "%.6f", value)
    }
}
