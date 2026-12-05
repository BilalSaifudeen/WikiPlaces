import Foundation

/// Test resource files. Files in `WikiPlacesTests/` are copied into the test bundle by Xcode.
enum Fixtures {
    private final class BundleToken {}

    static func data(_ name: String, extension fileExtension: String = "json") throws -> Data {
        let bundle = Bundle(for: BundleToken.self)
        guard let url = bundle.url(forResource: name, withExtension: fileExtension) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try Data(contentsOf: url)
    }
}
