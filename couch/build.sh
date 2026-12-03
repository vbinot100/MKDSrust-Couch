#!/usr/bin/env bash
# GPL-3.0-or-later. Build from the user's own cartridge; never overwrite a build.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
if [[ $# != 2 ]]; then echo "Usage: bash couch/build.sh OWN_ROM.nds NEW_OUTPUT_DIR" >&2; exit 2; fi
rom=$(realpath -- "$1")
out=$(realpath -m -- "$2")
[[ -f "$rom" ]] || { echo "Missing ROM" >&2; exit 2; }
[[ ! -e "$out" ]] || { echo "Output exists; choose a fresh directory" >&2; exit 2; }
case "$out/" in "$repo/"*) echo "Use an output directory outside the source checkout" >&2; exit 2;; esac
cache="${XDG_CACHE_HOME:-$HOME/.cache}/mkdsrust-couch-v15"
mkdir -p "$cache" "$(dirname -- "$out")"
# Build both tools from this source, not a launcher-embedded upstream version.
cargo build --release --manifest-path "$repo/1_build_tool/Cargo.toml" --bin mkds_builder --target-dir "$cache/builder"
cargo build --release --manifest-path "$repo/2_native_game/Cargo.toml" --features gen --bin mkds_gen --target-dir "$cache/generator"
"$cache/builder/release/mkds_builder" "$rom" --build --source "$repo" --out "$out" --cache-dir "$cache/workspace" --generator "$cache/generator/release/mkds_gen" --mod widescreen --no-source
test -x "$out/game"
echo "Built locally: $out. Run: bash couch/run.sh '$out'"
