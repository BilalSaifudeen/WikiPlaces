import SwiftUI

/// The search screen, shown as a sheet: type a place, pick a suggestion, open it in Wikipedia.
struct PlaceSearchView: View {
    @Bindable var viewModel: PlaceSearchViewModel

    /// Keyboard focus of the search field. The screen opens with the keyboard up, and picking a suggestion hides it.
    @FocusState private var isSearchFieldFocused: Bool
    /// VoiceOver focus: after a pick, VoiceOver moves to the primary button.
    @AccessibilityFocusState private var isOpenButtonFocused: Bool

    var body: some View {
        NavigationStack {
            // The ZStack gives the changing content a stable parent. Without it, leaving the empty state (a
            // `ContentUnavailableView`) on the first typed character rebuilt the safe-area insets, and the search field
            // lost keyboard focus, dropping the next keystrokes.
            ZStack { content }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))
                .safeAreaInset(edge: .top, spacing: 0) { searchField }
                .safeAreaInset(edge: .bottom, spacing: 0) { openButtonBar }
                .navigationTitle("Search")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { viewModel.close() }
                    }
                }
        }
        // Runs while the sheet is shown; closing the sheet cancels it, which stops the search.
        .task { await viewModel.receiveSuggestions() }
        .onChange(of: viewModel.state) { _, state in announce(state) }
        .onChange(of: viewModel.selection) { _, selection in
            guard let selection else { return }
            isSearchFieldFocused = false
            isOpenButtonFocused = true
            AccessibilityNotification.Announcement("\(selection.title) selected").post()
        }
        .alert(
            "Couldn’t open this place",
            isPresented: Binding(
                get: { viewModel.openFailureMessage != nil },
                set: { if !$0 { viewModel.openFailureMessage = nil } }
            ),
            presenting: viewModel.openFailureMessage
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

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color(.secondaryLabel))
                .accessibilityHidden(true)
            TextField(
                "City, address or landmark",
                text: Binding(get: { viewModel.query }, set: { viewModel.updateQuery($0) })
            )
            .focused($isSearchFieldFocused)
            // The screen opens with the keyboard up. Set on the field itself: focus set on the whole sheet's
            // `onAppear` is lost while the sheet is still being presented.
            .onAppear { isSearchFieldFocused = true }
            .submitLabel(.search)
            .autocorrectionDisabled()
            .accessibilityLabel("Search for a place")
            .accessibilityHint("Pick a result, then open it in Wikipedia.")
            .accessibilityAddTraits(.isSearchField)
            if !viewModel.query.isEmpty {
                Button {
                    viewModel.updateQuery("")
                    isSearchFieldFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color(.tertiaryLabel))
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 10)
        .frame(minHeight: 44)
        .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemGroupedBackground))
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            ContentUnavailableView {
                Image(systemName: "magnifyingglass")
                    .accessibilityHidden(true)
            } description: {
                Text("Search for a city, address or landmark, then open it in Wikipedia.")
            }
        case .searching:
            HStack(spacing: 8) {
                ProgressView()
                Text("Searching…")
            }
            .foregroundStyle(Color(.secondaryLabel))
            // One element with our own label, as on the list screen: iOS's own spinner description differs between
            // machines.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Searching")
            .accessibilityAddTraits(.updatesFrequently)
        case .suggestions(let suggestions):
            List(suggestions) { suggestion in
                let isSelected = suggestion == viewModel.selection
                Button {
                    viewModel.select(suggestion)
                } label: {
                    SuggestionRow(suggestion: suggestion, isSelected: isSelected)
                }
                .accessibilityHint("Selects this place.")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .listRowBackground(isSelected ? Color.accentColor.opacity(0.12) : nil)
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.immediately)
        case .noResults(let query):
            ContentUnavailableView(
                "No places found for “\(query)”",
                systemImage: "magnifyingglass",
                description: Text("Check the spelling, or try a different city, address or landmark.")
            )
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn’t search right now", systemImage: "wifi.slash")
            } description: {
                Text(message)
            } actions: {
                Button("Try again") { viewModel.retry() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    private var openButtonBar: some View {
        Button {
            // A button action is synchronous, so it starts a task. It isn't tied to the sheet: if the sheet closes
            // meanwhile, the result is simply not shown.
            Task { await viewModel.openSelection() }
        } label: {
            Group {
                if viewModel.isOpening {
                    HStack(spacing: 8) {
                        ProgressView()
                            .tint(.white)
                        Text("Opening…")
                    }
                } else {
                    Label("Open in Wikipedia", systemImage: "arrow.up.right.square")
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        // Stays blue while opening, as in the design: the spinner and "Opening…" show that it's busy. A second tap
        // meanwhile is ignored by the view model.
        .disabled(viewModel.selection == nil)
        .accessibilityLabel(openButtonAccessibilityLabel)
        .accessibilityFocused($isOpenButtonFocused)
        .padding()
        .background(.bar)
    }

    private var openButtonAccessibilityLabel: String {
        if viewModel.isOpening, let selection = viewModel.selection {
            String(localized: "Opening \(selection.title) in Wikipedia")
        } else {
            String(localized: "Open in Wikipedia")
        }
    }

    /// Tells VoiceOver users about new results without moving their focus.
    private func announce(_ state: PlaceSearchViewState) {
        switch state {
        case .suggestions(let suggestions):
            AccessibilityNotification.Announcement(String(localized: "\(suggestions.count) results")).post()
        case .noResults(let query):
            AccessibilityNotification.Announcement(String(localized: "No places found for “\(query)”")).post()
        case .idle, .searching, .failed:
            break
        }
    }
}

#Preview("Suggestions") {
    PlaceSearchView(
        viewModel: PlaceSearchViewModel(
            service: PreviewPlaceSearchService(),
            wikipediaService: PreviewWikipediaService(),
            onClose: {},
            state: .suggestions(PreviewPlaceSearchService.amsterdamSuggestions),
            query: "Amst"
        )
    )
}

#Preview("Empty") {
    PlaceSearchView(
        viewModel: PlaceSearchViewModel(
            service: PreviewPlaceSearchService(),
            wikipediaService: PreviewWikipediaService(),
            onClose: {}
        )
    )
}

/// Previews never touch MapKit: every query suggests the same places.
private final class PreviewPlaceSearchService: PlaceSearchService {
    static let amsterdamSuggestions = [
        PlaceSuggestion(
            title: "Amsterdam",
            subtitle: "North Holland, Netherlands",
            titleHighlights: [NSRange(location: 0, length: 4)]
        ),
        PlaceSuggestion(
            title: "Amstelveen",
            subtitle: "North Holland, Netherlands",
            titleHighlights: [NSRange(location: 0, length: 4)]
        ),
    ]

    private var continuation: AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>>.Continuation?

    func suggestions() -> AsyncStream<Result<[PlaceSuggestion], PlaceSearchError>> {
        let (stream, continuation) = AsyncStream.makeStream(of: Result<[PlaceSuggestion], PlaceSearchError>.self)
        self.continuation = continuation
        return stream
    }

    func search(_ query: String) {
        continuation?.yield(.success(Self.amsterdamSuggestions))
    }

    func coordinate(for suggestion: PlaceSuggestion) async throws(PlaceSearchError) -> Coordinate {
        Coordinate(latitude: 52.3676, longitude: 4.9041)!
    }
}

/// Previews never leave the app; opening shows the "not installed" alert.
private struct PreviewWikipediaService: WikipediaService {
    func openPlaces(at coordinate: Coordinate) async -> Bool { false }
}
