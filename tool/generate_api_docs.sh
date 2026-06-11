#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

output="docs/api"

echo "generate_api_docs: dart pub get"
dart pub get

echo "generate_api_docs: dart doc -o $output"
dart doc -o "$output" .

echo "generate_api_docs: done → $output/index.html"
echo "Serve locally: dart pub global run dhttpd --path $output"
