import Foundation
import SwiftUI

@main
struct WikiPlacesApp: App {
    var body: some Scene {
        WindowGroup {
            if Self.isHostingTests {
                // The tests run inside this app and build every screen themselves, with mocks. Showing the real
                // screens here would load the live JSON from GitHub on every test run.
                EmptyView()
            } else {
                LiveAppView()
            }
        }
    }

    /// Xcode sets this variable when it launches the app to host a test bundle.
    private static let isHostingTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
}

/// Creates the live dependencies, so they only exist when the real app runs.
private struct LiveAppView: View {
    @State private var router = AppRouter(dependencies: .live())

    var body: some View {
        AppView(router: router)
    }
}
