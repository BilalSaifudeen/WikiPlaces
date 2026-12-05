import Foundation

@testable import WikiPlaces

/// Records the URLs it was asked to open and answers with `opens`.
final class URLOpenerMock: URLOpening {
    private let opens: Bool
    private(set) var openedURLs: [URL] = []

    init(opens: Bool) {
        self.opens = opens
    }

    func open(_ url: URL) async -> Bool {
        openedURLs.append(url)
        return opens
    }
}
