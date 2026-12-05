#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -s entry/src/main/resources/rawfile/stocks.json ]]; then
  echo "Missing stocks.json. Generate the material catalog as described in dev/testing/README.md." >&2
  exit 1
fi
out=$(mktemp -d "${TMPDIR:-/tmp}/spektralab-tests.XXXXXXXX")
for suite in scripts/test-*.mjs; do
  node "$suite"
done
flags=(-std=c++20 -O2 -Wall -Wextra)
display_flags=("${flags[@]}")
if [[ $(uname -s) == Linux ]]; then
  display_flags+=(-fopenmp)
fi
"${CXX:-c++}" "${display_flags[@]}" scripts/test-raw-display.cpp -o "$out/test-raw-display"
"$out/test-raw-display"
"${CXX:-c++}" "${flags[@]}" -pthread scripts/test-render-quality.cpp native/render_quality.cpp -o "$out/test-render-quality"
"$out/test-render-quality"
echo "PASS native RAW display and render quality isolation"
