import Testing

@testable import WikiPlaces

struct LocationTests {
    private let amsterdam = Coordinate(latitude: 52.3547498, longitude: 4.8339215)!

    @Test func sameContentHasSameID() {
        #expect(
            Location(name: "Amsterdam", coordinate: amsterdam).id
                == Location(name: "Amsterdam", coordinate: amsterdam).id)
    }

    @Test func differentContentHasDifferentID() {
        #expect(Location(name: "Amsterdam", coordinate: amsterdam).id != Location(name: nil, coordinate: amsterdam).id)
    }
}
