#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
repo=$1; rom=$2; out=$3; root=$4
# Fail closed if a different container already uses our reserved name.
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 24.04 ]] || { echo 'Expected dedicated Ubuntu 24.04 container.' >&2; exit 1; }
[[ -r "$rom" && -f "$repo/couch/build.sh" ]] || { echo 'ROM/source not visible inside Distrobox; move them into your home directory.' >&2; exit 1; }
# sudo is strictly inside the rootless container, not on the host.
sudo -n apt-get update
sudo -n env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential pkg-config libasound2-dev libasound2-plugins libudev-dev \
    libx11-dev libx11-xcb-dev libxi-dev libxcursor-dev libxrandr-dev libxinerama-dev \
    libxfixes-dev libxkbcommon-dev libxkbcommon-x11-dev libwayland-dev \
    libvulkan1 mesa-vulkan-drivers libgl1 libgl1-mesa-dri libegl1 \
    curl ca-certificates xz-utils git python3 util-linux
rust="$root/toolchain/1.96.0-x86_64-unknown-linux-gnu"
if [[ ! -f "$rust/complete" || ! -x "$rust/bin/rustc" || ! -x "$rust/bin/cargo" ]]; then
    bash "$repo/launcher/install-toolchain.sh" "$rust" 1.96.0
fi
export PATH="$rust/bin:$PATH" RUSTC="$rust/bin/rustc"
export CARGO_HOME="$root/cargo-home" XDG_CACHE_HOME="$root/cache"
export CARGO_BUILD_JOBS=2
"$RUSTC" --version
bash "$repo/couch/build.sh" "$rom" "$out"
