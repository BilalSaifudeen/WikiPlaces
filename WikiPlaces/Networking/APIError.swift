import Foundation

/// Every way a request can fail. `APIClient.send` throws only this type (typed throws).
nonisolated enum APIError: Error, Equatable, Sendable {
    /// No usable response: offline, timeout, cancelled (`URLError.cancelled`), …
    case transport(URLError)
    /// The server answered with a status outside 200...299.
    case badStatus(Int)
    /// The body didn't match the expected type. Holds the decoder's description, for debugging.
    case decoding(String)
}
