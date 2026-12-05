import Foundation

/// A typed GET request: where to send it and what the response decodes to.
nonisolated protocol Request: Sendable {
    associatedtype Response: Decodable & Sendable

    /// Path appended to the client's base URL.
    var path: String { get }
}
