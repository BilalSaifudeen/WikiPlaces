# Testing

All tests live in `WikiPlacesTests`, a Swift Testing target hosted by the app. Its folders mirror
`WikiPlaces/`. Run them with ⌘U in the `WikiPlaces` scheme, or `scripts/test.sh` (same thing).
There are no UI or end-to-end tests.

## Unit tests

- Swift Testing only (`import Testing`, `@Test`, `#expect`, `#require`). No XCTest.
- Every view model and service has unit tests, including error and cancellation paths.
- Dependencies are replaced with hand-written mocks passed through `init`.
- Networking is tested by stubbing at the `URLSession` level with `StubURLProtocol`
  (`WikiPlacesTests/Support/`), so the real client code runs. Each stub gets its own host, so
  tests can run in parallel.
- Compare `URLError`s by `code`: `URLSession` adds `userInfo`, so equal codes aren't `==`.
- Test data files (e.g. a copy of `locations.json`) live in a `Fixtures/` folder next to the tests
  and are loaded with `Fixtures.data(_:)`. Xcode copies them into the test bundle.
- Tests that wait on something async get a `.timeLimit` so a bug can't hang the run.

## Snapshot tests

- pointfreeco/swift-snapshot-testing, through a shared `assertScreenSnapshots(of:)` helper in
  `WikiPlacesTests/Support/`.
- Every screen and shared component gets:
  1. `default`: default Dynamic Type size
  2. `accessibility3`: `accessibility3` Dynamic Type size
  3. `voiceover`: the accessibility snapshot (see below)
- `default` and `accessibility3` show **light and dark mode side by side** in one image.
- Small tolerance, set once in `SnapshotPrecision`: `precision` 0.998 (up to 0.2% of pixels may
  differ) and `perceptualPrecision` 0.98 (a pixel matches when the difference is invisible, ΔE ≤ 2).
  - Why: CI renders on a virtual machine, local runs on Apple Silicon. Same Xcode, runtime and
    device, but large text gets slightly different anti-aliased glyph edges: about 0.14% of
    pixels at `accessibility3` and in `voiceover`. `default` matches exactly.
  - What still fails: missing, moved or resized elements, colour and layout changes, clipped text.
  - What can pass: a change of a few pixels, such as a one-letter typo. Text is checked by unit
    tests and the `voiceover` labels, not by pixels alone.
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
- Tests are hosted by the app, so every test run launches it first. When it detects a test host
  (`XCTestConfigurationFilePath`), `WikiPlacesApp` shows an empty view instead of the real screens:
  no live dependencies, no network, and launch code doesn't count as covered without a test.
- Coverage is a floor, not proof; behaviour must still be tested explicitly.

## CI

`.github/workflows/ci.yml` runs on every pull request to `main` and every push to `main`, on the
`xcode-27` GitHub runner with Xcode 27.1 and the simulator from `scripts/config.sh`. It checks
formatting, builds, runs all tests and enforces coverage, using the same scripts as local runs.
