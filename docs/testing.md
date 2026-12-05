# Testing

All tests live in `WikiPlacesTests`, a Swift Testing target hosted by the app. Its folders mirror
`WikiPlaces/`. Run them with ⌘U in the `WikiPlaces` scheme, or `scripts/test.sh` (same thing).
There are no UI or end-to-end tests.

## Unit tests

- Swift Testing only (`import Testing`, `@Test`, `#expect`, `#require`). No XCTest.
- Every view model and service has unit tests, including error and cancellation paths.
- Dependencies are replaced with hand-written mocks passed through `init`.
- Networking is tested by stubbing at the `URLSession` level (`URLProtocol`), so the real client
  code runs.

## Snapshot tests

- pointfreeco/swift-snapshot-testing, through a shared `assertScreenSnapshots(of:)` helper in
  `WikiPlacesTests/Support/`.
- Every screen and shared component gets:
  1. `default`: default Dynamic Type size
  2. `accessibility3`: `accessibility3` Dynamic Type size
  3. `voiceover`: the accessibility snapshot (see below)
- `default` and `accessibility3` show **light and dark mode side by side** in one image.
- Exact match: no `precision` or `perceptualPrecision` tolerance.
- One pinned simulator device and iOS version, shared by local runs and CI: `scripts/config.sh`.
- Reference images are committed in `Snapshots/`, which mirrors the test folders:
  `WikiPlacesTests/App/AppViewTests.swift` → `Snapshots/App/AppViewTests/snapshots.default.png`.
  They can't live inside `WikiPlacesTests/`: that folder is synchronized with the test target, so
  Xcode would copy the images into the test bundle, and same-named images would break the build.
- A missing reference is recorded on the first run (and that run fails). To re-record changed ones:
  `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=failed scripts/test.sh`.
- When a snapshot changes on purpose, re-record it, check the new image, and say why in the PR.
- CI runs with recording set to `never`, so a missing reference image fails the build. Failed
  snapshots (reference, actual and difference) are uploaded as the `failed-snapshots` artifact of
  the run.

## Accessibility tests

- cashapp/AccessibilitySnapshot, used as a snapshot strategy alongside the normal snapshots.
- Every screen gets an accessibility snapshot (`voiceover`): it shows each VoiceOver element with
  its label, value, traits and reading order.
- Fix labels/traits/order in the view rather than re-recording, unless the change is intended.

## Coverage

- Minimum 90% line coverage of the app target (`WikiPlaces.app`; the test bundle is excluded).
- `scripts/coverage.sh` enforces it locally and in CI.
- Because tests are hosted by the app, every test run launches the app first: code that runs at
  launch (e.g. the root view) counts as covered even without a test for it. Coverage is a floor,
  not proof; behaviour must still be tested explicitly.

## CI

`.github/workflows/ci.yml` runs on every pull request to `main` and every push to `main`, on the
`xcode-27` GitHub runner with Xcode 27.1 and the simulator from `scripts/config.sh`. It checks
formatting, builds, runs all tests and enforces coverage, using the same scripts as local runs.
