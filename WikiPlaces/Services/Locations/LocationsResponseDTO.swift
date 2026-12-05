import Foundation

/// Mirrors the locations JSON: `{"locations": [{"name": …, "lat": …, "long": …}]}`.
nonisolated struct LocationsResponseDTO: Decodable, Sendable {
    let locations: [LocationDTO]
}

nonisolated struct LocationDTO: Decodable, Sendable {
    let name: String?
    let latitude: Double
    let longitude: Double

    private enum CodingKeys: String, CodingKey {
        case name
        case latitude = "lat"
        case longitude = "long"
    }
}

extension LocationsResponseDTO {
    /// Domain locations, skipping entries whose coordinates are out of range.
    nonisolated func toDomain() -> [Location] {
        locations.compactMap { $0.toDomain() }
    }
}

extension LocationDTO {
    /// `nil` when the coordinates are out of range.
    nonisolated func toDomain() -> Location? {
        guard let coordinate = Coordinate(latitude: latitude, longitude: longitude) else { return nil }
        return Location(name: name, coordinate: coordinate)
    }
}
