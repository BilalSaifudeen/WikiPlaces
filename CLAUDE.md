# WikiPlaces

SwiftUI app that lists interesting locations and opens them in a modified Wikipedia app
(Places tab, at the given coordinates). Users can also search for a place by name.

- Locations JSON: https://raw.githubusercontent.com/abnamrocoesd/assignment-ios/main/locations.json
- Targets iPhone and iPad, iOS 17+, Swift 6 language mode.

## Layout

```
WikiPlaces.xcodeproj   one app target (WikiPlaces) + one app-hosted test target (WikiPlacesTests)
WikiPlaces/            app sources, grouped in folders (see docs/architecture.md)
WikiPlacesTests/       tests, folders mirror WikiPlaces/
Snapshots/             snapshot reference images, folders mirror WikiPlacesTests/
docs/                  architecture, testing and concurrency rules
scripts/               build, format, test, coverage and snapshot-table scripts; config.sh pins the simulator
.github/workflows/     CI (GitHub Actions, xcode-27 runner)
```

## Rules

@docs/architecture.md
@docs/testing.md

Concurrency rules: [docs/concurrency.md](docs/concurrency.md). Read it before writing async code,
actors, `Sendable` types or anything that crosses isolation domains.

## Commands

```bash
scripts/install-hooks.sh   # once per clone: formats staged Swift files on commit
scripts/format.sh          # format everything (--check to only check, as CI does)
scripts/build.sh           # build the app for the pinned simulator
scripts/test.sh            # all tests through the WikiPlaces scheme (same as ⌘U), with coverage
scripts/coverage.sh        # fails below 90% line coverage of the app target
scripts/snapshot-table.sh  # before/after snapshot table for the PR description
```

## How we work

- The user decides. For any choice not covered by the docs, present options with a
  recommendation and wait. Do not assume.
- Teach while implementing: explain Swift Concurrency and AccessibilitySnapshot concepts at the
  point they appear in the code, tied to that code.
- Small commits that build and pass tests, Conventional Commit messages, a branch per change,
  rebase-merge into `main`.
- Fill in the PR template; paste the output of `scripts/snapshot-table.sh` in its snapshot section.
- No Claude attribution in commits or PRs.
