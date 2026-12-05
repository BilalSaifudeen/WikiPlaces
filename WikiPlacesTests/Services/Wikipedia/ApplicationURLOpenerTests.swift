import Foundation
import Testing

@testable import WikiPlaces

struct ApplicationURLOpenerTests {
    /// The real `UIApplication.open`: no app handles this scheme, so nothing opens and it reports `false`.
    @Test func reportsFalseWhenNoAppCanOpenTheURL() async throws {
        let url = try #require(URL(string: "wikiplaces-tests-no-such-app://places"))

        #expect(await ApplicationURLOpener().open(url) == false)
    }
}
