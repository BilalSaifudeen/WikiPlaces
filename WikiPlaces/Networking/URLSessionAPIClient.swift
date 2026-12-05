import Foundation

/// `APIClient` backed by `URLSession`.
nonisolated struct URLSessionAPIClient: APIClient {
    private let baseURL: URL
    private let session: URLSession

    init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    /// `@concurrent`: runs on the global executor, never on the caller's actor, so waiting for the network and
    /// decoding JSON don't use the main thread even when a main-actor view model calls this.
    @concurrent
    func send<R: Request>(_ request: R) async throws(APIError) -> R.Response {
        let url = baseURL.appending(path: request.path)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch {
            // URLSession throws URLError, including `.cancelled` when the task is cancelled. Typed throws make us
            // convert anything else too; a CancellationError still counts as cancelled.
            throw .transport(error as? URLError ?? URLError(error is CancellationError ? .cancelled : .unknown))
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw .transport(URLError(.badServerResponse))
        }
        // Only the status is checked: raw.githubusercontent.com serves JSON as `text/plain`.
        guard (200...299).contains(httpResponse.statusCode) else {
            throw .badStatus(httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(R.Response.self, from: data)
        } catch {
            throw .decoding(String(describing: error))
        }
    }
}
