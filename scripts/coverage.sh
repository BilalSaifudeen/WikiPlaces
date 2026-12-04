#!/usr/bin/env bash
# Checks line coverage of the app target (WikiPlaces.app; the test bundle is excluded) against a
# minimum. Exits 1 when coverage is below the minimum. When run in GitHub Actions, also writes a
# table to the job summary.
#
#   scripts/coverage.sh                       uses build/TestResults.xcresult and a 90% minimum
#   COVERAGE_MIN=80 scripts/coverage.sh path/to/Result.xcresult
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

result_bundle="${1:-build/TestResults.xcresult}"
minimum="${COVERAGE_MIN:-90}"

report=$(xcrun xccov view --report --json "$result_bundle" |
    jq '[.targets[] | select(.name == "WikiPlaces.app")
         | {name, covered: .coveredLines, executable: .executableLines}]')

covered=$(jq '[.[].covered] | add // 0' <<<"$report")
executable=$(jq '[.[].executable] | add // 0' <<<"$report")

table="| Target | Covered lines | Coverage |
|---|---:|---:|
$(jq -r '.[] | "| \(.name) | \(.covered)/\(.executable) | \(if .executable == 0 then "–" else "\((.covered * 1000 / .executable | floor) / 10)%" end) |"' <<<"$report")"

if ((executable == 0)); then
    summary="No measurable lines yet: coverage check passes."
    status=0
else
    percent=$(jq -n "($covered * 1000 / $executable | floor) / 10")
    if jq -e -n "$covered * 100 >= $minimum * $executable" >/dev/null; then
        summary="Coverage ${percent}% meets the ${minimum}% minimum."
        status=0
    else
        summary="Coverage ${percent}% is below the ${minimum}% minimum."
        status=1
    fi
fi

echo "$table"
echo
echo "$summary"

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    {
        echo "## Code coverage"
        echo
        echo "$table"
        echo
        echo "**$summary**"
    } >>"$GITHUB_STEP_SUMMARY"
fi

exit "$status"
