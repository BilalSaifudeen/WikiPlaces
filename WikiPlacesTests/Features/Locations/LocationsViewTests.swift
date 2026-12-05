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
        assertScreenSnapshots(of: screen(.loaded(LocationFixtures.all)))
    }

    @Test func empty() {
        assertScreenSnapshots(of: screen(.empty))
    }

    @Test func failed() {
        assertScreenSnapshots(
            of: screen(.failed(message: "You’re offline. Check your internet connection and try again.")))
    }

    private func screen(_ state: LocationsViewState) -> some View {
        NavigationStack {
            LocationsView(
                viewModel: LocationsViewModel(
                    service: LocationsServiceMock(.pending), wikipediaService: WikipediaServiceMock(), state: state))
        }
    }
}
