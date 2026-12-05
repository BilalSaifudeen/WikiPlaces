import Foundation
import MapKit

/// `PlaceSearchService` backed by MapKit: `MKLocalSearchCompleter` suggests places while typing, and `MKLocalSearch`
/// looks up the coordinates of the chosen one. Worldwide, and no location permission is needed.
///
/// Main actor (the target default), unlike most services: the completer is a UI-driven object that calls its
/// delegate on the main thread.
final class MapKitPlaceSearchService: NSObject, PlaceSearchService {
    /// Sends a search request and returns the coordinates of the places found, best match first.
    typealias Lookup = (MKLocalSearch.Request) async throws -> [CLLocationCoordinate2D]

    /// The live lookup: asks Apple's servers.
    static let mapKitLookup: Lookup = { request in
        // Suspends until MapKit answers; the main thread stays free meanwhile.
        try await MKLocalSearch(request: request).start().mapItems.map(\.placemark.coordinate)
    }

    private let completer = MKLocalSearchCompleter()
    private let lookup: Lookup
    private var continuation: AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>>.Continuation?
    /// The completion behind each suggestion, so `coordinate(for:)` can look up exactly that place.
    private var completions: [PlaceSuggestion: any PlaceCompletion] = [:]

    /// - Parameter lookup: Replaced in tests, so the code around the network call runs offline.
    init(lookup: @escaping Lookup = mapKitLookup) {
        self.lookup = lookup
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func suggestions() -> AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>> {
        // The delegate is a callback API; an AsyncStream turns it into values a task can `for await`. Only the newest
        // result matters, so older ones that weren't read yet are dropped.
        let (stream, continuation) = AsyncStream.makeStream(
            of: Result<[PlaceSuggestion], PlaceSearchError>.self,
            bufferingPolicy: .bufferingNewest(1)
        )
        self.continuation?.finish()
        self.continuation = continuation
        // Runs when the consuming task is cancelled (the screen closed). The closure may run on any thread, so it hops
        // to the main actor before touching the completer.
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.completer.cancel() }
        }
        return stream
    }

    func search(_ query: String) {
        completer.queryFragment = query
    }

    func coordinate(for suggestion: PlaceSuggestion) async throws(PlaceSearchError) -> Coordinate {
        let request: MKLocalSearch.Request
        if let completion = completions[suggestion] {
            request = completion.searchRequest()
        } else {
            request = MKLocalSearch.Request()
            request.naturalLanguageQuery = [suggestion.title, suggestion.subtitle].joined(separator: ", ")
        }

        let coordinates: [CLLocationCoordinate2D]
        do {
            coordinates = try await lookup(request)
        } catch {
            throw Task.isCancelled ? .cancelled : PlaceSearchError(error)
        }

        guard let first = coordinates.first,
            let coordinate = Coordinate(latitude: first.latitude, longitude: first.longitude)
        else {
            throw .notFound
        }
        return coordinate
    }

    /// Turns the completer's results into suggestions and delivers them. Separate from the delegate method so tests
    /// can pass their own `PlaceCompletion`s: MapKit's completions can't be created outside a real search.
    func deliver(_ results: [any PlaceCompletion]) {
        var suggestions: [PlaceSuggestion] = []
        var completions: [PlaceSuggestion: any PlaceCompletion] = [:]
        for result in results {
            let suggestion = PlaceSuggestion(
                title: result.title,
                subtitle: result.subtitle,
                titleHighlights: result.titleHighlightRanges.map(\.rangeValue)
            )
            // MapKit sometimes repeats a result; the list needs unique ids.
            guard completions[suggestion] == nil else { continue }
            completions[suggestion] = result
            suggestions.append(suggestion)
        }
        self.completions = completions
        continuation?.yield(.success(suggestions))
    }
}

extension MapKitPlaceSearchService: MKLocalSearchCompleterDelegate {
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        deliver(completer.results)
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        continuation?.yield(.failure(PlaceSearchError(error)))
    }
}

/// The parts of an `MKLocalSearchCompletion` the service reads, so tests can supply their own.
protocol PlaceCompletion {
    var title: String { get }
    var subtitle: String { get }
    var titleHighlightRanges: [NSValue] { get }
    /// The request that looks up this exact place.
    func searchRequest() -> MKLocalSearch.Request
}

extension MKLocalSearchCompletion: PlaceCompletion {
    func searchRequest() -> MKLocalSearch.Request {
        MKLocalSearch.Request(completion: self)
    }
}
