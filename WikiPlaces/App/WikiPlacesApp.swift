import SwiftUI

@main
struct WikiPlacesApp: App {
    @State private var router = AppRouter(dependencies: .live())

    var body: some Scene {
        WindowGroup {
            AppView(router: router)
        }
    }
}
