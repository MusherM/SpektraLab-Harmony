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
    local dir="$1"
    [[ "$(git -C "$dir" rev-parse HEAD)" == "$commit" ]] || return 1
    [[ "$(git -C "$dir" rev-parse 'HEAD^{tree}')" == "$tree" ]] || return 1
    [[ -z "$(git -C "$dir" status --porcelain --ignored)" ]] || return 1
    [[ -f "$dir/src/decoders/nikonhe.cpp" ]] || return 1
}

if [[ -d "$source/.git" ]]; then
    verify_tree "$source" || { echo "LibRaw at $source is not the pinned, clean tree; not touched." >&2; exit 1; }
else
    rm -rf "$source.partial"
    mkdir -p "$source.partial"
    git -C "$source.partial" init --quiet
    git -C "$source.partial" remote add origin "$url"
    git -C "$source.partial" fetch --quiet --depth 1 origin "$commit"
    git -C "$source.partial" checkout --quiet FETCH_HEAD
    if ! verify_tree "$source.partial"; then
        rm -rf "$source.partial"
        echo "Fetched LibRaw does not match the pinned commit/tree." >&2
        exit 1
    fi
    mv "$source.partial" "$source"
fi

echo "$source"
