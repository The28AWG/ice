#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

chmod +x .githooks/pre-commit
git config core.hooksPath .githooks

echo "Git hooks path set to .githooks (pre-commit: analyze + DCM metrics)"
