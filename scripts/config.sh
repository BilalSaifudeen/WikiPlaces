# Shared settings for the build and test scripts, used locally and in CI.
# Snapshot tests compare images exactly, so local runs and CI must use the same simulator.

# Xcode 27.1 (27A9275): the default Xcode on GitHub's `xcode-27` runner.
# iPhone 17 on iOS 27.0 (24A434): available both on that runner and locally.
DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=27.0}"

# Resolved Swift packages live here so CI can cache them.
SOURCE_PACKAGES_DIR="build/SourcePackages"
