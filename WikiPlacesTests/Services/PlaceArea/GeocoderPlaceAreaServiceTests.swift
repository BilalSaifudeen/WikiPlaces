import CoreLocation
import Foundation
import Testing
import os

@testable import WikiPlaces

/// The geocoder is replaced with fake placemarks, so the mapping runs offline. Real lookups need Apple's servers and
/// are checked on a simulator.
struct GeocoderPlaceAreaServiceTests {
    private let amsterdam = Coordinate(latitude: 52.3547, longitude: 4.8340)!

    @Test(arguments: [
        (
            FakePlacemark(areasOfInterest: ["Rijksmuseum"], locality: "Amsterdam", country: "Netherlands"),
            PlaceArea(landmark: "Rijksmuseum", city: "Amsterdam", region: "Netherlands")
        ),
        (
            FakePlacemark(areasOfInterest: ["Springvandsplænen", "Zealand"], locality: "Frederiksberg"),
            PlaceArea(landmark: "Springvandsplænen", city: "Frederiksberg", region: nil)
        ),
        (FakePlacemark(country: "India"), PlaceArea(landmark: nil, city: nil, region: "India")),
        (FakePlacemark(ocean: "Atlantic Ocean"), PlaceArea(landmark: nil, city: nil, region: "Atlantic Ocean")),
        (FakePlacemark(inlandWater: "Lake Geneva"), PlaceArea(landmark: nil, city: nil, region: "Lake Geneva")),
        (FakePlacemark(), nil),
    ])
    func mapsThePlacemark(placemark: FakePlacemark, area: PlaceArea?) async {
        let service = GeocoderPlaceAreaService(lookup: { _ in [placemark] })

        #expect(await service.area(at: amsterdam) == area)
    }

    @Test func usesTheBestMatch() async {
        let service = GeocoderPlaceAreaService(lookup: { _ in
            [FakePlacemark(locality: "Amsterdam", country: "Netherlands"), FakePlacemark(country: "Belgium")]
        })

        #expect(await service.area(at: amsterdam) == PlaceArea(landmark: nil, city: "Amsterdam", region: "Netherlands"))
    }

    @Test func asksForTheGivenCoordinate() async {
        let asked = LocationLog()
        let service = GeocoderPlaceAreaService(lookup: { location in
            asked.append(location.coordinate)
            return []
        })

        _ = await service.area(at: amsterdam)

        #expect(asked.coordinates.map(\.latitude) == [52.3547])
        #expect(asked.coordinates.map(\.longitude) == [4.8340])
    }

    @Test func returnsNilWhenNothingIsFound() async {
        let service = GeocoderPlaceAreaService(lookup: { _ in [] })

        #expect(await service.area(at: amsterdam) == nil)
    }

    @Test func returnsNilWhenTheLookupFails() async {
        let service = GeocoderPlaceAreaService(lookup: { _ in throw URLError(.notConnectedToInternet) })

        #expect(await service.area(at: amsterdam) == nil)
    }
}

/// Stands in for `CLPlacemark`, which only the geocoder can create.
nonisolated struct FakePlacemark: AreaPlacemark, Sendable {
    var areasOfInterest: [String]? = nil
    var locality: String? = nil
    var country: String? = nil
    var ocean: String? = nil
    var inlandWater: String? = nil
}

/// Records the coordinates the lookup received. The lookup closure is `@Sendable`, so the log uses a lock.
private nonisolated final class LocationLog: Sendable {
    private let lock = OSAllocatedUnfairLock<[CLLocationCoordinate2D]>(initialState: [])

    var coordinates: [CLLocationCoordinate2D] { lock.withLock { $0 } }

    func append(_ coordinate: CLLocationCoordinate2D) {
        lock.withLock { $0.append(coordinate) }
    }
}
