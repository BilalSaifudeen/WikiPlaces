import Foundation
import Testing

@testable import WikiPlaces

struct LocationsResponseDTOTests {
    @Test func decodesTheRealPayload() throws {
        let response = try JSONDecoder().decode(LocationsResponseDTO.self, from: Fixtures.data("locations"))

        #expect(response.locations.map(\.name) == ["Amsterdam", "Mumbai", "Copenhagen", nil])
        #expect(response.locations[0].latitude == 52.3547498)
        #expect(response.locations[0].longitude == 4.8339215)
    }

    @Test func mapsToDomainKeepingEntriesWithoutName() throws {
        let response = try JSONDecoder().decode(LocationsResponseDTO.self, from: Fixtures.data("locations"))

        #expect(response.toDomain() == LocationFixtures.all)
    }

    @Test func skipsEntriesWithOutOfRangeCoordinates() {
        let response = LocationsResponseDTO(locations: [
            LocationDTO(name: "Valid", latitude: 10, longitude: 20),
            LocationDTO(name: "Latitude too big", latitude: 91, longitude: 20),
            LocationDTO(name: "Longitude too small", latitude: 10, longitude: -181),
        ])

        #expect(response.toDomain().map(\.name) == ["Valid"])
    }

    @Test func failsOnMissingCoordinate() {
        let json = Data(#"{"locations": [{"name": "No longitude", "lat": 1}]}"#.utf8)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(LocationsResponseDTO.self, from: json)
        }
    }
}

/// The locations in `Fixtures/locations.json`, as domain models.
enum LocationFixtures {
    static let all = [
        Location(name: "Amsterdam", coordinate: Coordinate(latitude: 52.3547498, longitude: 4.8339215)!),
        Location(name: "Mumbai", coordinate: Coordinate(latitude: 19.0823998, longitude: 72.8111468)!),
        Location(name: "Copenhagen", coordinate: Coordinate(latitude: 55.6713442, longitude: 12.523785)!),
        Location(name: nil, coordinate: Coordinate(latitude: 40.4380638, longitude: -3.7495758)!),
    ]
}
