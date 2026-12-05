import AccessibilitySnapshot
import SnapshotTesting
import SwiftUI
import Testing
import UIKit

/// The single device all snapshots are rendered for (iPhone 17, portrait, in points).
/// Keep in sync with the simulator pinned in `scripts/config.sh`.
enum SnapshotDevice {
    static let size = CGSize(width: 402, height: 874)
    /// iPad Pro 13-inch in landscape, the widest screen the app runs on. Rendered on the pinned iPhone simulator at
    /// this size, which is enough for layouts that depend only on width (see `ReadableWidth`).
    static let iPadLandscape = CGSize(width: 1376, height: 1032)
}

/// How closely a snapshot must match its reference: exactly.
///
/// Local runs and CI render identically as long as the inputs are the same: the simulator in `scripts/config.sh`,
/// and the language and region pinned in the scheme's test action (English, US). See docs/testing.md.
enum SnapshotPrecision {
    /// Share of pixels that must match.
    static let pixels: Float = 1
    /// How close a pixel must be to count as matching.
    static let perceptual: Float = 1
}

/// Records or verifies the standard snapshot set for a screen (see docs/testing.md):
///
/// 1. `default`: light and dark mode side by side, default Dynamic Type size
/// 2. `accessibility3`: light and dark mode side by side, `accessibility3` Dynamic Type size
/// 3. `voiceover`: AccessibilitySnapshot overlay of every VoiceOver element, its description and reading order
///
/// Snapshots are compared with `SnapshotPrecision`. Reference images live outside the test target, in
/// `Snapshots/`, mirroring the test's folder (see `snapshotDirectory(for:)`).
func assertScreenSnapshots(
    of view: some View,
    size: CGSize = SnapshotDevice.size,
    fileID: StaticString = #fileID,
    file filePath: StaticString = #filePath,
    testName: String = #function,
    line: UInt = #line,
    column: UInt = #column
) {
    let view = AnyView(view)
    let directory = snapshotDirectory(for: filePath)
    let sideBySideSize = CGSize(width: size.width * 2, height: size.height)

    for (name, category) in [
        ("default", UIContentSizeCategory.large),
        ("accessibility3", UIContentSizeCategory.accessibilityExtraLarge),
    ] {
        let failure = verifySnapshot(
            of: LightAndDarkViewController(rootView: view),
            as: .image(
                precision: SnapshotPrecision.pixels,
                perceptualPrecision: SnapshotPrecision.perceptual,
                size: sideBySideSize,
                traits: UITraitCollection(preferredContentSizeCategory: category)
            ),
            named: name,
            snapshotDirectory: directory,
            fileID: fileID,
            file: filePath,
            testName: testName,
            line: line,
            column: column
        )
        record(failure, fileID: fileID, filePath: filePath, line: line, column: column)
    }

    let failure = verifySnapshot(
        of: view,
        // Tests run inside WikiPlaces.app, so the accessibility parser uses the real host app.
        as: .accessibilityImage(
            size: size,
            precision: SnapshotPrecision.pixels,
            perceptualPrecision: SnapshotPrecision.perceptual
        ),
        named: "voiceover",
        snapshotDirectory: directory,
        fileID: fileID,
        file: filePath,
        testName: testName,
        line: line,
        column: column
    )
    record(failure, fileID: fileID, filePath: filePath, line: line, column: column)
}

/// `Snapshots/<test folder>/<test file>/` at the repository root, e.g. `WikiPlacesTests/App/AppViewTests.swift`
/// → `Snapshots/App/AppViewTests/`.
///
/// The images can't sit next to the tests: `WikiPlacesTests/` is a synchronized folder, so Xcode would copy every
/// PNG into the test bundle, and same-named images from different tests would break the build.
func snapshotDirectory(for filePath: StaticString) -> String {
    let testFile = URL(fileURLWithPath: "\(filePath)")
    var components = testFile.deletingPathExtension().pathComponents
    guard let testsIndex = components.lastIndex(of: "WikiPlacesTests") else {
        preconditionFailure("Snapshot tests must live in WikiPlacesTests/: \(filePath)")
    }
    components[testsIndex] = "Snapshots"
    return NSString.path(withComponents: components)
}

/// Reports a snapshot failure as a Swift Testing issue at the call site of `assertScreenSnapshots`.
private func record(_ failure: String?, fileID: StaticString, filePath: StaticString, line: UInt, column: UInt) {
    guard let failure else { return }
    Issue.record(
        Comment(rawValue: failure),
        sourceLocation: SourceLocation(
            fileID: "\(fileID)",
            filePath: "\(filePath)",
            line: Int(line),
            column: Int(column)
        )
    )
}

/// Shows the same SwiftUI view twice, left in light mode and right in dark mode, so one image covers both.
final class LightAndDarkViewController: UIViewController {
    private let rootView: AnyView

    init(rootView: AnyView) {
        self.rootView = rootView
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func loadView() {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually

        for style in [UIUserInterfaceStyle.light, .dark] {
            let host = UIHostingController(rootView: rootView)
            // Overriding the style on each half is what SwiftUI reads as `colorScheme`.
            host.overrideUserInterfaceStyle = style
            addChild(host)
            stack.addArrangedSubview(host.view)
            host.didMove(toParent: self)
        }

        view = stack
    }
}
