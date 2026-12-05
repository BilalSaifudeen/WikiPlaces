import Foundation
import os

/// What a stubbed request answers with.
nonisolated enum StubResponse: Sendable {
    case success(statusCode: Int = 200, data: Data = Data())
    case failure(URLError)
    /// Never answers, so a test can cancel the request while it's in flight.
    case pending
}

/// Answers `URLSession` requests from memory, so the real `URLSessionAPIClient` code runs without a network.
///
/// Every stub gets its own made-up host (`<uuid>.stub`), so tests running in parallel never see each other's stubs.
nonisolated final class StubURLProtocol: URLProtocol {
    private struct Stub {
        let response: StubResponse
        let onStart: @Sendable (URLRequest) -> Void
    }

    /// Shared across URL loading threads, so it's guarded by a lock.
    private static let stubs = OSAllocatedUnfairLock<[String: Stub]>(initialState: [:])

    /// A session and base URL whose requests are answered with `response`. `onStart` is called with each request
    /// when it starts loading.
    static func session(
        answering response: StubResponse,
        onStart: @escaping @Sendable (URLRequest) -> Void = { _ in }
    ) -> (session: URLSession, baseURL: URL) {
        let host = "\(UUID().uuidString).stub"
        stubs.withLock { $0[host] = Stub(response: response, onStart: onStart) }

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return (URLSession(configuration: configuration), URL(string: "https://\(host)")!)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let host = url.host(),
            let stub = Self.stubs.withLock({ $0[host] })
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        stub.onStart(request)

        switch stub.response {
        case .success(let statusCode, let data):
            let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let error):
            client?.urlProtocol(self, didFailWithError: error)
        case .pending:
            break
        }
    }

    /// Called when the session task is cancelled. A `.pending` stub has not answered yet, so report the cancellation,
    /// as a real network load would.
    override func stopLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
    }
}
