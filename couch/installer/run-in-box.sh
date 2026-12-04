#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
root=$1; shift
cd -- "$root/game"
[[ -x ./game && -d assets ]] || { echo 'Build missing.' >&2; exit 1; }
# Match the working Steam Deck XWayland path; preserve DISPLAY and XAUTHORITY.
unset WAYLAND_DISPLAY WAYLAND_SOCKET LD_PRELOAD LD_LIBRARY_PATH
export ALSA_CONFIG_PATH="$root/alsa-pulse.conf"
export PULSE_SERVER="unix:${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/pulse/native"
export MKDS_LOCAL_WM=1 MKDS_COUCH_NATIVE=1 MKDS_DATA_DIR="$PWD/data" MKDS_COUCH_DATA="$PWD/data"
mkdir -p data/logs
exec 9>data/couch.lock
flock -n 9 || { echo 'Game already running.' >&2; exit 1; }
./game --assets "$PWD/assets" "$@" 2>&1 | tee data/logs/gaming.log
