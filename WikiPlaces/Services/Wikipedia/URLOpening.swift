import UIKit

/// Opens a URL in another app. Tests use a fake that records the URLs instead.
///
/// Main actor (the target default), unlike the other services: `UIApplication` may only be used on the main thread.
protocol URLOpening {
    /// Returns `false` when no installed app can open `url`.
    func open(_ url: URL) async -> Bool
}

struct ApplicationURLOpener: URLOpening {
    func open(_ url: URL) async -> Bool {
        // The async version of `open(_:options:completionHandler:)`: it suspends until iOS has tried to open the
        // other app, without blocking the main thread, and reports whether it succeeded.
        await UIApplication.shared.open(url)
    }
}
