import CoreLocation
import Foundation
import MapKit
import Testing

@testable import WikiPlaces

/// The MapKit wrapper's own logic, run offline: results go in through `deliver(_:)` as fake completions, and the
/// coordinate lookup is replaced. The real MapKit calls need Apple's servers, so they are checked on a simulator.
@Suite(.timeLimit(.minutes(1)))
struct MapKitPlaceSearchServiceTests {
    // MARK: Suggestions

    @Test func deliversCompleterResults() async {
        let service = MapKitPlaceSearchService(lookup: { _ in [] })
        let suggestions = service.suggestions()

        // A completer that hasn't searched has no results, so this delivers an empty list.
        service.completerDidUpdateResults(MKLocalSearchCompleter())

        var iterator = suggestions.makeAsyncIterator()
        #expect(await iterator.next() == .success([]))
    }

    @Test func mapsResultsToSuggestionsWithoutDuplicates() async {
        let service = MapKitPlaceSearchService(lookup: { _ in [] })
        let suggestions = service.suggestions()

        service.deliver([
            FakeCompletion(title: "Amsterdam", subtitle: "Netherlands", highlights: [NSRange(location: 0, length: 4)]),
            FakeCompletion(title: "Amstelveen", subtitle: "Netherlands"),
            FakeCompletion(title: "Amsterdam", subtitle: "Netherlands", highlights: [NSRange(location: 0, length: 4)]),
        ])

        var iterator = suggestions.makeAsyncIterator()
        #expect(
            await iterator.next()
                == .success([
                    PlaceSuggestion(
                        title: "Amsterdam",
                        subtitle: "Netherlands",
                        titleHighlights: [NSRange(location: 0, length: 4)]
                    ),
                    PlaceSuggestion(title: "Amstelveen", subtitle: "Netherlands", titleHighlights: []),
                ])
        )
    }

    @Test func deliversFailures() async {
        let service = MapKitPlaceSearchService(lookup: { _ in [] })
        let suggestions = service.suggestions()

        service.completer(MKLocalSearchCompleter(), didFailWithError: URLError(.notConnectedToInternet))

        var iterator = suggestions.makeAsyncIterator()
        #expect(await iterator.next() == .failure(.offline))
    }

    @Test func aNewStreamEndsThePreviousOne() async {
        let service = MapKitPlaceSearchService(lookup: { _ in [] })
        let first = service.suggestions()

        _ = service.suggestions()

        var iterator = first.makeAsyncIterator()
        #expect(await iterator.next() == nil)
    }

    // MARK: Coordinates

    @Test func looksUpTheChosenSuggestionsOwnRequest() async throws {
        let requests = RequestLog()
        let service = MapKitPlaceSearchService(lookup: { request in
            requests.queries.append(request.naturalLanguageQuery)
            return [CLLocationCoordinate2D(latitude: 52.3676, longitude: 4.9041)]
        })
        _ = service.suggestions()
        service.deliver([FakeCompletion(title: "Amsterdam", subtitle: "Netherlands")])

        let coordinate = try await service.coordinate(
            for: PlaceSuggestion(title: "Amsterdam", subtitle: "Netherlands", titleHighlights: [])
        )

        #expect(coordinate == Coordinate(latitude: 52.3676, longitude: 4.9041))
        #expect(requests.queries == ["fake: Amsterdam"])
    }

    @Test func searchesByNameForAnUnknownSuggestion() async throws {
        let requests = RequestLog()
        let service = MapKitPlaceSearchService(lookup: { request in
            requests.queries.append(request.naturalLanguageQuery)
            return [CLLocationCoordinate2D(latitude: 48.8584, longitude: 2.2945)]
        })

        _ = try await service.coordinate(
            for: PlaceSuggestion(title: "Eiffel Tower", subtitle: "Paris, France", titleHighlights: [])
        )

        #expect(requests.queries == ["Eiffel Tower, Paris, France"])
    }

    @Test func usesTheBestMatch() async throws {
        let service = MapKitPlaceSearchService(lookup: { _ in
            [
                CLLocationCoordinate2D(latitude: 52.3676, longitude: 4.9041),
                CLLocationCoordinate2D(latitude: 1, longitude: 1),
            ]
        })

        let coordinate = try await service.coordinate(for: Self.amsterdam)

        #expect(coordinate == Coordinate(latitude: 52.3676, longitude: 4.9041))
    }

    @Test func throwsNotFoundWithoutResults() async {
        let service = MapKitPlaceSearchService(lookup: { _ in [] })

        await #expect(throws: PlaceSearchError.notFound) {
            try await service.coordinate(for: Self.amsterdam)
        }
    }

    @Test func throwsNotFoundForAnInvalidCoordinate() async {
        // MapKit marks a missing location with kCLLocationCoordinate2DInvalid (-180, -180).
        let service = MapKitPlaceSearchService(lookup: { _ in [kCLLocationCoordinate2DInvalid] })

        await #expect(throws: PlaceSearchError.notFound) {
            try await service.coordinate(for: Self.amsterdam)
        }
    }

    @Test func mapsLookupErrors() async {
        let service = MapKitPlaceSearchService(lookup: { _ in throw URLError(.notConnectedToInternet) })

        await #expect(throws: PlaceSearchError.offline) {
            try await service.coordinate(for: Self.amsterdam)
        }
    }

    @Test func reportsCancellation() async {
        // The lookup waits until its task is cancelled, then fails the way MapKit does: with an error that isn't a
        // `CancellationError`. The service still reports `.cancelled`, because the task was cancelled.
        let service = MapKitPlaceSearchService(lookup: { _ in
            while !Task.isCancelled { await Task.yield() }
            throw URLError(.unknown)
        })

        let task = Task { try await service.coordinate(for: Self.amsterdam) }
        task.cancel()

        await #expect(throws: PlaceSearchError.cancelled) {
            try await task.value
        }
    }

    private static let amsterdam = PlaceSuggestion(title: "Amsterdam", subtitle: "Netherlands", titleHighlights: [])
}

/// Stands in for `MKLocalSearchCompletion`, which only a real search can create.
private struct FakeCompletion: PlaceCompletion {
    let title: String
    let subtitle: String
    let titleHighlightRanges: [NSValue]

    init(title: String, subtitle: String, highlights: [NSRange] = []) {
        self.title = title
        self.subtitle = subtitle
        self.titleHighlightRanges = highlights.map { NSValue(range: $0) }
    }

    /// Marks the query, so tests can tell this request from the by-name fallback.
    func searchRequest() -> MKLocalSearch.Request {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "fake: \(title)"
        return request
    }
}

/// Records the queries the lookup received.
private final class RequestLog {
    var queries: [String?] = []
}
