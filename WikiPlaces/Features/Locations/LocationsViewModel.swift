import Foundation
import Observation

/// State and actions of the locations screen.
///
/// Main actor (the target default): SwiftUI reads `state` on the main thread, and every change to it happens here.
/// The service does its work off the main actor (`@concurrent`); each `await` below is where this view model waits
/// without blocking the main thread.
@Observable
final class LocationsViewModel {
    private(set) var state: LocationsViewState
    /// Set when a refresh fails while locations are shown; the view shows it as an alert and keeps the list.
    var refreshFailureMessage: String?
    /// Set when Wikipedia couldn't be opened; the view shows it as an alert.
    var isWikipediaUnavailable = false
    /// The area under each row, by location. A location without an entry is still being looked up (or not yet).
    private(set) var areas: [Location.ID: AreaLookup]

    private let service: any LocationsService
    private let wikipediaService: any WikipediaService
    private let areaService: any PlaceAreaService
    /// Lookups that are running, so a row that appears again doesn't start a second one.
    private var areaLookupsInFlight: Set<Location.ID> = []

    /// `state` and `areas` let previews and snapshot tests start in a given state.
    init(
        service: any LocationsService,
        wikipediaService: any WikipediaService,
        areaService: any PlaceAreaService,
        state: LocationsViewState = .idle,
        areas: [Location.ID: AreaLookup] = [:]
    ) {
        self.service = service
        self.wikipediaService = wikipediaService
        self.areaService = areaService
        self.state = state
        self.areas = areas
    }

    /// Loads when nothing has been loaded yet. Called from the view's `.task`, which runs again every time the view
    /// appears; only the first time should load.
    func loadIfNeeded() async {
        guard state == .idle else { return }
        await load()
    }

    /// Loads the locations, replacing whatever is shown with the loading state. Used for the first load and for
    /// "Try again".
    func load() async {
        let previous = state
        state = .loading
        do {
            state = Self.state(for: try await service.locations())
        } catch {
            // `error` is `APIError`: typed throws tell the compiler nothing else can arrive here.
            guard let message = Self.message(for: error) else {
                // Cancelled (e.g. the view went away): stop quietly and leave the screen as it was.
                state = previous
                return
            }
            state = .failed(message: message)
        }
    }

    /// Pull to refresh: keeps the list on screen while loading. A failure keeps the list and reports the error in
    /// `refreshFailureMessage`.
    func refresh() async {
        do {
            state = Self.state(for: try await service.locations())
            // Keep the areas that were found; the others are looked up again when their rows appear.
            areas = areas.filter { $0.value != .unavailable }
        } catch {
            refreshFailureMessage = Self.message(for: error)
        }
    }

    /// Opens `location` in Wikipedia's Places tab, or reports that Wikipedia isn't available.
    func open(_ location: Location) async {
        // Both run on the main actor, so this `await` only waits for iOS to answer; it doesn't switch threads.
        let opened = await wikipediaService.openPlaces(at: location.coordinate)
        isWikipediaUnavailable = !opened
    }

    /// Looks up the area under `location`'s row, once. Called from the row's `.task`: it runs when the row appears and
    /// is cancelled when the row scrolls away, so only visible rows ask, a few at a time (Apple limits how fast an app
    /// may geocode).
    func loadArea(for location: Location) async {
        guard areas[location.id] == nil, !areaLookupsInFlight.contains(location.id) else { return }
        areaLookupsInFlight.insert(location.id)
        defer { areaLookupsInFlight.remove(location.id) }

        let area = await areaService.area(at: location.coordinate)
        // Cancelled: the row went away. Leave no entry, so the lookup runs again when it comes back.
        guard !Task.isCancelled else { return }
        areas[location.id] = area.map(AreaLookup.found) ?? .unavailable
    }

    private static func state(for locations: [Location]) -> LocationsViewState {
        locations.isEmpty ? .empty : .loaded(locations)
    }

    /// The message to show for `error`, or `nil` when the load was cancelled and nothing should be shown.
    private static func message(for error: APIError) -> String? {
        guard case .transport(let urlError) = error else {
            return String(localized: "Something went wrong while loading places. Try again later.")
        }
        switch urlError.code {
        case .cancelled:
            return nil
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
            return String(localized: "You’re offline. Check your internet connection and try again.")
        case .timedOut, .cannotFindHost, .cannotConnectToHost:
            return String(localized: "The places server couldn’t be reached. Try again in a moment.")
        default:
            return String(localized: "Something went wrong while loading places. Try again later.")
        }
    }
}

/// The result of looking up the area under a row.
enum AreaLookup: Equatable {
    case found(PlaceArea)
    /// Nothing found or the lookup failed; the row shows the coordinate instead.
    case unavailable
}
