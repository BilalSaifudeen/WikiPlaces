import SwiftUI

/// Root view of the app: the locations list in a navigation stack.
struct AppView: View {
    let router: AppRouter

    var body: some View {
        NavigationStack {
            LocationsView(viewModel: router.locationsViewModel)
        }
    }
}
