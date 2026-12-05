import Foundation

/// Opens places in the modified Wikipedia app.
protocol WikipediaService {
    /// Opens Wikipedia's Places tab at `coordinate`. Returns `false` when Wikipedia couldn't be opened, usually
    /// because it isn't installed.
    func openPlaces(at coordinate: Coordinate) async -> Bool
}

/// Main actor, like `URLOpening`, which it calls.
struct LiveWikipediaService: WikipediaService {
    private let opener: any URLOpening

    init(opener: any URLOpening) {
        self.opener = opener
    }

    func openPlaces(at coordinate: Coordinate) async -> Bool {
        await opener.open(WikipediaDeepLink.places(at: coordinate))
    }
}
