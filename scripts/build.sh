#!/usr/bin/env bash
# Builds the WikiPlaces app for the pinned iOS simulator (no code signing).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source scripts/config.sh

xcodebuild build \
    -project WikiPlaces.xcodeproj \
    -scheme WikiPlaces \
    -destination "$DESTINATION" \
    -clonedSourcePackagesDirPath "$SOURCE_PACKAGES_DIR" \
    CODE_SIGNING_ALLOWED=NO
