import Foundation
import Testing

@testable import WikiPlaces

struct WikipediaDeepLinkTests {
    @Test(arguments: [
        // 4.8339215 is stored as slightly less in binary, so it rounds down.
        (52.3547498, 4.8339215, "wikipedia://places?lat=52.354750&lon=4.833921"),
        (-33.8567844, -151.2152967, "wikipedia://places?lat=-33.856784&lon=-151.215297"),
        (0, 0, "wikipedia://places?lat=0.000000&lon=0.000000"),
        (90, 180, "wikipedia://places?lat=90.000000&lon=180.000000"),
        (-90, -180, "wikipedia://places?lat=-90.000000&lon=-180.000000"),
        // Tiny values stay plain decimals; `Double`'s description would write `1e-05`.
        (0.00001, -0.00001, "wikipedia://places?lat=0.000010&lon=-0.000010"),
    ])
    func buildsThePlacesLink(latitude: Double, longitude: Double, link: String) throws {
        let coordinate = try #require(Coordinate(latitude: latitude, longitude: longitude))

        #expect(WikipediaDeepLink.places(at: coordinate).absoluteString == link)
    }
}
