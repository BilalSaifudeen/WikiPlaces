import Testing

@testable import WikiPlaces

struct CoordinateTests {
    @Test(arguments: [(52.3547498, 4.8339215), (-90, -180), (90, 180), (0, 0)])
    func acceptsValidValues(latitude: Double, longitude: Double) throws {
        let coordinate = try #require(Coordinate(latitude: latitude, longitude: longitude))
        #expect(coordinate.latitude == latitude)
        #expect(coordinate.longitude == longitude)
    }

    @Test(arguments: [(90.000001, 0), (-90.000001, 0), (0, 180.000001), (0, -180.000001), (.nan, 0), (0, .nan)])
    func rejectsOutOfRangeValues(latitude: Double, longitude: Double) {
        #expect(Coordinate(latitude: latitude, longitude: longitude) == nil)
    }
}
