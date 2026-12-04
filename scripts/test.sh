#!/usr/bin/env bash
# Runs all tests (WikiPlacesTests: unit, snapshot, accessibility snapshot) through the WikiPlaces
# scheme on the pinned iOS simulator, with code coverage. Same as ⌘U in Xcode.
# Writes the result bundle to build/TestResults.xcresult.
#
#   scripts/test.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source scripts/config.sh

result_bundle="build/TestResults.xcresult"
rm -rf "$result_bundle"
mkdir -p build

xcodebuild test \
    -project WikiPlaces.xcodeproj \
    -scheme WikiPlaces \
    -destination "$DESTINATION" \
    -clonedSourcePackagesDirPath "$SOURCE_PACKAGES_DIR" \
    -enableCodeCoverage YES \
    -resultBundlePath "$result_bundle"
