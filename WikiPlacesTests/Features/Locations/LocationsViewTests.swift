import SwiftUI
import Testing

@testable import WikiPlaces

/// One snapshot set per state. The view model starts in that state; its service never answers, so nothing changes
/// while the snapshot is taken.
struct LocationsViewTests {
    @Test func loading() {
        assertScreenSnapshots(of: screen(.loading))
    }

    @Test func loaded() {
        // Every kind of row: a city, a landmark next to a city, still loading (placeholder), and a nameless location
        // titled by its landmark. The coordinate fallback is in `unavailableAreas`.
        let locations = LocationFixtures.all
        assertScreenSnapshots(
            of: screen(
                .loaded(locations),
                areas: [
                    locations[0].id: .found(PlaceArea(landmark: nil, city: "Amsterdam", region: "Netherlands")!),
                    locations[1].id: .found(PlaceArea(landmark: "Bandra Fort", city: "Mumbai", region: "India")!),
                    locations[3].id: .found(
                        PlaceArea(landmark: "Parque de la Casa de Campo", city: "Madrid", region: "Spain")!),
                ]
            )
        )
    }

    /// A named and a nameless location whose areas couldn't be found: both show their coordinate.
    @Test func unavailableAreas() {
        let locations = [LocationFixtures.all[0], LocationFixtures.all[3]]
        assertScreenSnapshots(
            of: screen(
                .loaded(locations),
                areas: [locations[0].id: .unavailable, locations[1].id: .unavailable]
            )
        )
    }

    @Test func empty() {
        assertScreenSnapshots(of: screen(.empty))
    }

    @Test func failed() {
        assertScreenSnapshots(
            of: screen(.failed(message: "You’re offline. Check your internet connection and try again.")))
    }

    private func screen(_ state: LocationsViewState, areas: [Location.ID: AreaLookup] = [:]) -> some View {
        NavigationStack {
            LocationsView(
                viewModel: LocationsViewModel(
                    service: LocationsServiceMock(.pending), wikipediaService: WikipediaServiceMock(),
                    areaService: PlaceAreaServiceMock(), state: state,
                    areas: areas))
        }
    }
}
