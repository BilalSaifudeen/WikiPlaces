import SwiftUI

/// The root screen: the list of locations from the assignment JSON.
struct LocationsView: View {
    @Bindable var viewModel: LocationsViewModel

    var body: some View {
        content
            .navigationTitle("Places")
            // `.task` starts when the view appears and is cancelled when it disappears, so a load never outlives
            // the screen. The view model treats that cancellation as "stop quietly".
            .task { await viewModel.loadIfNeeded() }
            .alert(
                "Couldn’t refresh places",
                isPresented: Binding(
                    get: { viewModel.refreshFailureMessage != nil },
                    set: { if !$0 { viewModel.refreshFailureMessage = nil } }
                ),
                presenting: viewModel.refreshFailureMessage
            ) { _ in
                Button("OK") {}
            } message: { message in
                Text(message)
            }
            .alert("Wikipedia isn’t installed", isPresented: $viewModel.isWikipediaUnavailable) {
                Button("OK") {}
            } message: {
                Text("WikiPlaces opens places in the modified Wikipedia app. Install it and try again.")
            }
    }

    private var content: some View {
        stateContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The same grouped background as the list, so switching states doesn't flash between colours.
            .background(Color(.systemGroupedBackground))
    }

    @ViewBuilder
    private var stateContent: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView("Loading places…")
                // One element with our own label. Without this, iOS adds its own description of the spinner
                // ("In progress"), which differs between machines and would make the voiceover snapshot unstable.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Loading places")
                .accessibilityAddTraits(.updatesFrequently)
        case .loaded(let locations):
            List {
                Section {
                    ForEach(locations) { location in
                        // A button row: VoiceOver reads it as one button, and the hint says what happens.
                        Button {
                            // A button action is synchronous, so it starts a task for the async open.
                            Task { await viewModel.open(location) }
                        } label: {
                            LocationRow(location: location, area: viewModel.areas[location.id])
                        }
                        .accessibilityHint("Opens the place in Wikipedia.")
                        // Per row: starts when the row appears, cancelled when it scrolls away. `List` only builds
                        // the rows on screen, so a long list doesn't send every lookup at once.
                        .task { await viewModel.loadArea(for: location) }
                    }
                } footer: {
                    Text("Tapping a place opens it in the Wikipedia app’s Places tab. Pull down to refresh.")
                }
            }
            .readableScrollContentWidth()
            // `.refreshable` runs the closure in a task SwiftUI owns and keeps the spinner until it returns.
            .refreshable { await viewModel.refresh() }
        case .empty:
            ContentUnavailableView(
                "No places yet",
                systemImage: "mappin.slash",
                description: Text("When the server returns places, they appear here.")
            )
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn’t load places", systemImage: "wifi.slash")
            } description: {
                Text(message)
            } actions: {
                // A button action is synchronous, so it starts a task. It isn't tied to the view's lifetime,
                // which is fine for one short request.
                Button("Try again") {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}

#Preview("Loaded") {
    NavigationStack {
        LocationsView(
            viewModel: LocationsViewModel(
                service: PreviewLocationsService(),
                wikipediaService: PreviewWikipediaService(),
                areaService: PreviewPlaceAreaService(),
                state: .loaded([
                    Location(name: "Amsterdam", coordinate: Coordinate(latitude: 52.3547, longitude: 4.8340)!),
                    Location(name: nil, coordinate: Coordinate(latitude: 40.4380, longitude: -3.7495)!),
                ])
            )
        )
    }
}

#Preview("Failed") {
    NavigationStack {
        LocationsView(
            viewModel: LocationsViewModel(
                service: PreviewLocationsService(),
                wikipediaService: PreviewWikipediaService(),
                areaService: PreviewPlaceAreaService(),
                state: .failed(message: "You’re offline. Check your internet connection and try again.")
            )
        )
    }
}

/// Previews never touch the network.
private nonisolated struct PreviewLocationsService: LocationsService {
    func locations() async throws(APIError) -> [Location] { [] }
}

/// Previews never leave the app; tapping a row shows the "not installed" alert.
private struct PreviewWikipediaService: WikipediaService {
    func openPlaces(at coordinate: Coordinate) async -> Bool { false }
}

/// Previews never geocode; every row shows its coordinate.
private nonisolated struct PreviewPlaceAreaService: PlaceAreaService {
    func area(at coordinate: Coordinate) async -> PlaceArea? { nil }
}
