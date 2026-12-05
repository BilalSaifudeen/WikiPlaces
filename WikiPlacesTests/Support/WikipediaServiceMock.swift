@testable import WikiPlaces

/// Records the coordinates it was asked to open and answers with `opens`.
///
/// Main actor (the test target's default), like the protocol, so tests read `openedCoordinates` directly.
final class WikipediaServiceMock: WikipediaService {
    private let opens: Bool
    private(set) var openedCoordinates: [Coordinate] = []

    init(opens: Bool = true) {
        self.opens = opens
    }

    func openPlaces(at coordinate: Coordinate) async -> Bool {
        openedCoordinates.append(coordinate)
        return opens
    }
}
