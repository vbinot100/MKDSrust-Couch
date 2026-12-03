#!/usr/bin/env bash
# GPL-3.0-or-later. Launch a locally built bundle, with separate portable data.
set -euo pipefail
[[ $# -ge 1 ]] || { echo "Usage: bash couch/run.sh BUILD_DIR [game options]" >&2; exit 2; }
cd -- "$1"; shift
[[ -x ./game && -d ./assets && -x ./play ]] || { echo "Invalid local build directory" >&2; exit 2; }
mkdir -p data/logs
export MKDS_LOCAL_WM=1 MKDS_COUCH_NATIVE=1 MKDS_COUCH_DATA="$PWD/data"
# Use the upstream portable launcher to establish the build-local save/settings paths.
# Steam Deck users may need to run this inside their configured Linux Distrobox.
exec 9>data/couch.lock
flock -n 9 || { echo "Couch game already running" >&2; exit 1; }
./play "$@" 2>&1 | tee data/logs/gaming.log
