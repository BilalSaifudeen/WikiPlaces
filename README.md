# WikiPlaces

A SwiftUI app that lists places and opens each one in the Wikipedia app's Places tab, at its
coordinates. It needs the modified Wikipedia app described [below](#modified-wikipedia-app).

## Tech stack

- Swift 6 language mode, SwiftUI, iOS 17+, iPhone and iPad
- Xcode 27.1
- MVVM with `@Observable` view models, constructor injection and a composition root
  (`AppDependencies`)
- Swift Concurrency throughout: main actor by default, `async`/`await` services, `AsyncStream`
  around MapKit's delegate API, task cancellation tied to views
- MapKit (place search) and Core Location (reverse geocoding); no third-party code in the app
- [swift-format](https://github.com/swiftlang/swift-format) (bundled with Xcode), applied by a
  pre-commit hook

More detail: [architecture](docs/architecture.md) and [concurrency](docs/concurrency.md).

## Getting started

Open `WikiPlaces.xcodeproj` and run the `WikiPlaces` scheme, or use the scripts:

```bash
scripts/install-hooks.sh   # once per clone: formats staged Swift files on commit
scripts/build.sh           # build for the pinned simulator
scripts/test.sh            # all tests, with coverage (same as ⌘U)
scripts/coverage.sh        # fails below 90% line coverage
scripts/format.sh --check  # formatting check, as CI runs it
```

## Testing

All tests are in one app-hosted target, `WikiPlacesTests`. Details: [testing](docs/testing.md).

- **Unit tests** with Swift Testing. Every view model and service is tested, including error and
  cancellation paths, using hand-written mocks. Networking is stubbed at the `URLSession` level,
  so the real client code runs. MapKit and Core Location sit behind small seams, so their mapping
  is tested offline.
- **Snapshot tests** with [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing).
  Every screen is recorded at the default and `accessibility3` Dynamic Type sizes, each with
  light and dark mode side by side.
- **Accessibility tests** with [AccessibilitySnapshot](https://github.com/cashapp/AccessibilitySnapshot):
  one image per screen showing every VoiceOver element, its label, traits and reading order.
- **Coverage:** at least 90% line coverage of the app, enforced locally and in CI.

Snapshots are compared exactly, with no tolerance. Reference images live in `Snapshots/`. To
re-record the ones that changed:

```bash
TEST_RUNNER_SNAPSHOT_TESTING_RECORD=failed scripts/test.sh
```

## CI and device configuration

GitHub Actions ([ci.yml](.github/workflows/ci.yml)) runs on every pull request and push to
`main`: formatting check, build, tests and the coverage gate, using the same scripts as above.
Failed snapshots are uploaded as an artifact.

Exact snapshot matching only works when every rendering input is the same locally and in CI, so
these are pinned:

| Setting | Value | Where |
|---|---|---|
| Xcode | 27.1 | `DEVELOPER_DIR` in the workflow, on GitHub's `xcode-27` runner |
| Simulator | iPhone 17, iOS 27.0 | [`scripts/config.sh`](scripts/config.sh) |
| Language and region | English (US) | the scheme's test action |

To run on another simulator, set `DESTINATION`, for example
`DESTINATION="platform=iOS Simulator,name=iPhone 17 Pro,OS=27.0" scripts/test.sh`. Snapshot tests
will then fail, since their references come from the pinned device.

## Modified Wikipedia app

The Wikipedia app is modified to open its Places tab at given coordinates.

- Branch: [`feat/places-coordinates-deep-link`](https://github.com/BilalSaifudeen/wikipedia-ios/tree/feat/places-coordinates-deep-link)
  on the fork, [pull request](https://github.com/BilalSaifudeen/wikipedia-ios/pull/1)
- Build: check out the branch, run `./scripts/setup` from the repository root, open
  `Wikipedia.xcodeproj` and run the **Wikipedia** scheme on the same simulator as WikiPlaces.

The link contract:

```
wikipedia://places?lat=<latitude>&lon=<longitude>
```

- Decimal degrees with `.` as separator; `lat` in [-90, 90], `lon` in [-180, 180].
- Wikipedia opens the Places tab centred on the coordinates. When it was launched by the link, it
  skips onboarding and the location prompt.
- Missing or invalid values open the Places tab without centring.

Known gap: when Wikipedia is already running and still showing onboarding, with its About screen
open, a link doesn't reach the Places tab. Launching Wikipedia from the link works.
