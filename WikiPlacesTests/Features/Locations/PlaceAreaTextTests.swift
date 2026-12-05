import Testing

@testable import WikiPlaces

/// The texts a row builds from a `PlaceArea`.
struct PlaceAreaTextTests {
    @Test(arguments: [
        (PlaceArea(landmark: "Rijksmuseum", city: "Amsterdam", region: "Netherlands"), "Rijksmuseum, Amsterdam"),
        (PlaceArea(landmark: "Bandra Fort", city: nil, region: "India"), "Bandra Fort, India"),
        (PlaceArea(landmark: nil, city: "Amsterdam", region: "Netherlands"), "Amsterdam, Netherlands"),
        (PlaceArea(landmark: nil, city: nil, region: "India"), "India"),
        (PlaceArea(landmark: nil, city: "Singapore", region: "Singapore"), "Singapore"),
        (PlaceArea(landmark: "Vondelpark", city: nil, region: nil), "Vondelpark"),
    ])
    func subtitle(area: PlaceArea?, text: String) throws {
        #expect(try #require(area).subtitle == text)
    }

    @Test func subtitleBelowALandmarkLeavesTheLandmarkOut() throws {
        let area = try #require(PlaceArea(landmark: "Parque de la Casa de Campo", city: "Madrid", region: "Spain"))

        #expect(area.subtitleBelowLandmark == "Madrid, Spain")
    }

    @Test func subtitleBelowALandmarkIsNilWithoutCityOrRegion() throws {
        let area = try #require(PlaceArea(landmark: "Vondelpark", city: nil, region: nil))

        #expect(area.subtitleBelowLandmark == nil)
    }

    @Test func anAreaNeedsAtLeastOnePart() {
        #expect(PlaceArea(landmark: nil, city: nil, region: nil) == nil)
    }
}
