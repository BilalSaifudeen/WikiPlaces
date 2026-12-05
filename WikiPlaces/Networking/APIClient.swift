import Foundation

/// Sends typed requests and decodes their responses.
nonisolated protocol APIClient: Sendable {
    func send<R: Request>(_ request: R) async throws(APIError) -> R.Response
}
