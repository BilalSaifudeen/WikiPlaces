import Foundation
import Testing

@testable import WikiPlaces

struct LiveLocationsServiceTests {
    @Test func loadsAndMapsLocations() async throws {
        let (session, baseURL) = StubURLProtocol.session(answering: .success(data: try Fixtures.data("locations")))
        let service = LiveLocationsService(client: URLSessionAPIClient(baseURL: baseURL, session: session))

        #expect(try await service.locations() == LocationFixtures.all)
    }

    @Test func passesErrorsThrough() async {
        let (session, baseURL) = StubURLProtocol.session(answering: .success(statusCode: 500))
        let service = LiveLocationsService(client: URLSessionAPIClient(baseURL: baseURL, session: session))

        await #expect(throws: APIError.badStatus(500)) {
            try await service.locations()
        }
    }

    @Test func requestsTheAssignmentURL() {
        let url = URL(string: "https://raw.githubusercontent.com")!.appending(path: LocationsRequest().path)

        #expect(
            url.absoluteString == "https://raw.githubusercontent.com/abnamrocoesd/assignment-ios/main/locations.json")
    }
}
