import Foundation
import MapKit
import Testing

@testable import WikiPlaces

struct PlaceSearchErrorTests {
    @Test(arguments: [
        URLError.Code.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .timedOut, .cannotFindHost,
        .cannotConnectToHost,
    ])
    func networkProblemsAreOffline(code: URLError.Code) {
        #expect(PlaceSearchError(URLError(code)) == .offline)
    }

    /// MapKit reports network problems as its own error, with the network error underneath.
    @Test func offlineUnderAMapKitError() {
        let error = NSError(
            domain: MKErrorDomain,
            code: Int(MKError.Code.serverFailure.rawValue),
            userInfo: [NSUnderlyingErrorKey: URLError(.notConnectedToInternet) as NSError]
        )

        #expect(PlaceSearchError(error) == .offline)
    }

    @Test func placemarkNotFoundIsNotFound() {
        let error = NSError(domain: MKErrorDomain, code: Int(MKError.Code.placemarkNotFound.rawValue))

        #expect(PlaceSearchError(error) == .notFound)
    }

    @Test func cancellationIsCancelled() {
        #expect(PlaceSearchError(CancellationError()) == .cancelled)
        #expect(PlaceSearchError(URLError(.cancelled)) == .cancelled)
    }

    @Test func anythingElseFailed() {
        #expect(PlaceSearchError(URLError(.badServerResponse)) == .failed)
        #expect(PlaceSearchError(NSError(domain: MKErrorDomain, code: Int(MKError.Code.unknown.rawValue))) == .failed)
    }
}
