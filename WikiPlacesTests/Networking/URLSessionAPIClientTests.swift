import Foundation
import Testing
import os

@testable import WikiPlaces

struct URLSessionAPIClientTests {
    // `nonisolated`: the client decodes off the main actor, so the `Decodable` conformance can't be main-actor-only
    // (the target's default).
    private nonisolated struct Payload: Decodable, Equatable, Sendable {
        let value: Int
    }

    private nonisolated struct PayloadRequest: Request {
        typealias Response = Payload
        let path = "some/path.json"
    }

    @Test func decodesTheResponse() async throws {
        let (session, baseURL) = StubURLProtocol.session(answering: .success(data: Data(#"{"value": 42}"#.utf8)))
        let client = URLSessionAPIClient(baseURL: baseURL, session: session)

        #expect(try await client.send(PayloadRequest()) == Payload(value: 42))
    }

    @Test func appendsThePathToTheBaseURL() async throws {
        let requestedURL = OSAllocatedUnfairLock<URL?>(initialState: nil)
        let (session, baseURL) = StubURLProtocol.session(answering: .success(data: Data(#"{"value": 1}"#.utf8))) {
            request in requestedURL.withLock { $0 = request.url }
        }

        _ = try await URLSessionAPIClient(baseURL: baseURL, session: session).send(PayloadRequest())

        #expect(requestedURL.withLock { $0 } == baseURL.appending(path: "some/path.json"))
    }

    @Test(arguments: [199, 300, 404, 500])
    func throwsBadStatusOutside2xx(statusCode: Int) async {
        let (session, baseURL) = StubURLProtocol.session(answering: .success(statusCode: statusCode))
        let client = URLSessionAPIClient(baseURL: baseURL, session: session)

        await #expect(throws: APIError.badStatus(statusCode)) {
            try await client.send(PayloadRequest())
        }
    }

    @Test func throwsTransportErrors() async {
        let (session, baseURL) = StubURLProtocol.session(answering: .failure(URLError(.notConnectedToInternet)))
        let client = URLSessionAPIClient(baseURL: baseURL, session: session)

        await #expect {
            try await client.send(PayloadRequest())
        } throws: { error in
            isTransportError(error, code: .notConnectedToInternet)
        }
    }

    @Test func throwsDecodingErrorForUnexpectedJSON() async {
        let (session, baseURL) = StubURLProtocol.session(answering: .success(data: Data(#"{"other": 1}"#.utf8)))
        let client = URLSessionAPIClient(baseURL: baseURL, session: session)

        await #expect {
            try await client.send(PayloadRequest())
        } throws: { error in
            guard case .decoding = error as? APIError else { return false }
            return true
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func throwsCancelledWhenTheTaskIsCancelled() async {
        let (started, startedContinuation) = AsyncStream<Void>.makeStream()
        let (session, baseURL) = StubURLProtocol.session(answering: .pending) { _ in
            startedContinuation.yield()
        }
        let client = URLSessionAPIClient(baseURL: baseURL, session: session)

        let task = Task { try await client.send(PayloadRequest()) }
        // Wait until the request is in flight, then cancel it.
        for await _ in started { break }
        task.cancel()

        await #expect {
            try await task.result.get()
        } throws: { error in
            isTransportError(error, code: .cancelled)
        }
    }

    /// Compares only the code: `URLSession` adds `userInfo` (such as the failing task) to the errors it throws, so two
    /// `URLError`s with the same code are usually not `==`.
    private func isTransportError(_ error: any Error, code: URLError.Code) -> Bool {
        guard case .transport(let urlError) = error as? APIError else { return false }
        return urlError.code == code
    }
}
