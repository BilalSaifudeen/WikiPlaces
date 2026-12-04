#!/usr/bin/env bash
# Prints a Markdown table of the snapshot images a branch changed, with before and after images,
# for pasting into the PR description. Push the branch first, or the "after" images will not load.
#
#   scripts/snapshot-table.sh              compares HEAD with origin/main
#   scripts/snapshot-table.sh origin/main my-branch
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

base_ref="${1:-origin/main}"
head_ref="${2:-HEAD}"

remote_url=$(git remote get-url origin)
repo=$(sed -E 's#(git@github\.com:|https://github\.com/)##; s#\.git$##' <<<"$remote_url")
base_sha=$(git merge-base "$base_ref" "$head_ref")
head_sha=$(git rev-parse "$head_ref")

image() { echo "<img src=\"https://raw.githubusercontent.com/$repo/$1/$2\" width=\"300\">"; }

row() {
    local status=$1 path=$2 new_path=${3:-}
    case "$status" in
    A) echo "| $(basename "$path" .png) | New | $(image "$head_sha" "$path") |" ;;
    D) echo "| $(basename "$path" .png) | $(image "$base_sha" "$path") | Removed |" ;;
    R*) echo "| $(basename "$new_path" .png) | $(image "$base_sha" "$path") | $(image "$head_sha" "$new_path") |" ;;
    *) echo "| $(basename "$path" .png) | $(image "$base_sha" "$path") | $(image "$head_sha" "$path") |" ;;
    esac
}

rows=$(git diff --name-status --find-renames "$base_sha" "$head_sha" -- '*/__Snapshots__/*.png' |
    while IFS=$'\t' read -r status path new_path; do row "$status" "$path" "$new_path"; done)

if [[ -z "$rows" ]]; then
    echo "No snapshot changes."
    exit 0
fi

echo "| Snapshot | Before | After |"
echo "|---|---|---|"
echo "$rows"
