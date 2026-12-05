import Foundation
import Testing

@testable import WikiPlaces

struct LiveWikipediaServiceTests {
    private let amsterdam = LocationFixtures.all[0].coordinate

    @Test func opensThePlacesLink() async {
        let opener = URLOpenerMock(opens: true)

        let opened = await LiveWikipediaService(opener: opener).openPlaces(at: amsterdam)

        #expect(opened)
        #expect(opener.openedURLs == [WikipediaDeepLink.places(at: amsterdam)])
    }

    @Test func reportsWhenWikipediaCantBeOpened() async {
        let opened = await LiveWikipediaService(opener: URLOpenerMock(opens: false)).openPlaces(at: amsterdam)

        #expect(!opened)
    }
}
