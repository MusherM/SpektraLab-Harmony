#!/usr/bin/env bash
# setup-libraw.sh -- fetch the LibRaw tree the app's RAW path is validated
# against: the pinned upstream commit that carries the Nikon HE/HE* decoder
# (src/decoders/nikonhe.cpp). LibRaw publishes it as a snapshot, so the pin is
# a commit id plus the tree id (a content hash over every file): a moved ref or
# a different tree is refused exactly as a bad archive would be.
#
# An existing tree is re-verified and never overwritten, so a locally patched
# LibRaw cannot silently become "the pinned source".
#
#   scripts/setup-libraw.sh [deps-dir]      (default: <repo>/.build/deps)
#
# The last line of stdout is the source directory, for SPEKTRALAB_LIBRAW_SOURCE.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
deps="${1:-$here/../.build/deps}"
mkdir -p "$deps"
deps="$(cd "$deps" && pwd)"

commit=1ff8b4c4d8c3f752971b8304cc17ed0b532a276e
tree=8ae46b22bfc6d16fcc7fef29635fda408efff3f3
url="https://github.com/LibRaw/LibRaw.git"
source="$deps/LibRaw-${commit:0:12}"

verify_tree() {   # $1 = a checkout; succeeds only on the pinned commit+tree, clean
    local dir="$1" status
    [[ "$(git -C "$dir" rev-parse HEAD)" == "$commit" ]] || return 1
    [[ "$(git -C "$dir" rev-parse 'HEAD^{tree}')" == "$tree" ]] || return 1
    status=$(git -C "$dir" status --porcelain --ignored --untracked-files=all) || return 1
    [[ -z "$status" ]] || return 1
    [[ -f "$dir/src/decoders/nikonhe.cpp" ]] || return 1
}

if [[ ! -e "$source" ]]; then
    partial=$(mktemp -d "$deps/.libraw.XXXXXXXX")
    trap 'rm -rf "$partial"' EXIT
    git -C "$partial" init --quiet
    git -C "$partial" remote add origin "$url"
    git -C "$partial" fetch --quiet --depth 1 origin "$commit"
    git -C "$partial" checkout --quiet FETCH_HEAD
    verify_tree "$partial" || { echo "Fetched LibRaw failed verification." >&2; exit 1; }
    # os.rename publishes the checkout atomically without nesting it in a
    # directory created by another builder.
    uv run --no-project python - "$partial" "$source" <<'PYTHON'
import errno
import os
import sys

try:
    os.rename(*sys.argv[1:])
except OSError as error:
    if error.errno not in (errno.EEXIST, errno.ENOTEMPTY):
        raise
PYTHON
fi
verify_tree "$source" || { echo "LibRaw at $source failed verification." >&2; exit 1; }
echo "$source"
