import SwiftUI

/// Root view of the app: the locations list, the button that opens the search, and the sheets.
///
/// The button and the sheet are added here rather than in `LocationsView`, so the list feature doesn't know about
/// the search feature.
struct AppView: View {
    @Bindable var router: AppRouter

    var body: some View {
        NavigationStack {
            LocationsView(viewModel: router.locationsViewModel)
                .safeAreaInset(edge: .bottom) {
                    Button {
                        router.presentPlaceSearch()
                    } label: {
                        Label("Search for a place", systemImage: "magnifyingglass")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    // Full width on iPhone; on iPad as wide as the list above it.
                    .frame(maxWidth: ReadableWidth.maximum)
                    .padding()
                }
        }
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .placeSearch(let viewModel):
                PlaceSearchView(viewModel: viewModel)
            }
        }
    }
}
