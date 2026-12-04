#!/usr/bin/env bash
# Points git at the repo's .githooks folder, so the pre-commit formatter runs.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git config core.hooksPath .githooks
echo "Git hooks installed from .githooks/"
