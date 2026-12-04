#!/usr/bin/env bash
# Formats Swift code with Apple's swift-format (bundled with Xcode), using .swift-format.
#
#   scripts/format.sh            format all Swift files in place
#   scripts/format.sh --check    only check; exit 1 and list files that are not formatted (used by CI)
#   scripts/format.sh FILE...    format only the given files (used by the pre-commit hook)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

paths=(WikiPlaces WikiPlacesTests)

if [[ "${1:-}" == "--check" ]]; then
    unformatted=()
    while IFS= read -r -d '' file; do
        if ! swift format format "$file" | cmp -s - "$file"; then
            unformatted+=("$file")
        fi
    done < <(find "${paths[@]}" -name '*.swift' -not -path '*/.build/*' -print0)

    if ((${#unformatted[@]} > 0)); then
        echo "These files are not formatted. Run scripts/format.sh to fix them:"
        printf '  %s\n' "${unformatted[@]}"
        exit 1
    fi
    echo "All Swift files are formatted."
elif (($# > 0)); then
    swift format format --in-place "$@"
else
    swift format format --in-place --recursive --parallel "${paths[@]}"
fi
