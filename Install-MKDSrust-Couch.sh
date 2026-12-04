#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# MKDSrust-Couch installer (SteamOS developer preview). Run as your desktop user.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
root="$HOME/.local/share/MKDSrust-Couch"
box=mkdsrust-couch-build
terminal=0; add_steam=ask; rom=; aspect=16:10; check=0
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:$PATH"
while (($#)); do
    case "$1" in
        --terminal) terminal=1; shift;;
        --rom) rom=${2:?Missing ROM path}; terminal=1; shift 2;;
        --aspect) aspect=${2:?Missing aspect ratio}; shift 2;;
        --no-steam) add_steam=no; shift;;
        --check) check=1; shift;;
        --help) echo 'Usage: Install-MKDSrust-Couch.sh [--check | --rom FILE [--aspect 16:9|16:10] [--no-steam]]'; exit 0;;
        *) echo "Unknown option: $1" >&2; exit 2;;
    esac
done
say_error() { echo "ERROR: $*" >&2; if [[ -z "$rom" ]] && command -v kdialog >/dev/null; then kdialog --title MKDSrust-Couch --error "$*" || :; fi; exit 1; }
[[ $(uname -s) == Linux && $(uname -m) == x86_64 && $EUID != 0 ]] || say_error 'Run on x86_64 Linux / SteamOS as your normal user, not root.'
[[ "$aspect" == 16:9 || "$aspect" == 16:10 ]] || say_error 'Aspect must be 16:9 or 16:10.'
for f in couch/build.sh couch/installer/build-in-box.sh couch/installer/run-in-box.sh couch/installer/play.sh couch/installer/steam_shortcut.py launcher/install-toolchain.sh 1_build_tool/Cargo.toml 2_native_game/Cargo.toml; do
    [[ -f "$repo/$f" ]] || say_error "Extract the full source package first: missing $f"
done
for tool in distrobox podman python3 sha256sum flock realpath tee pgrep install mktemp; do command -v "$tool" >/dev/null || say_error "Missing $tool. SteamOS should provide these tools; see docs/COUCH-INSTALLER.md."; done
if ((check)); then echo 'Host prerequisites found. No files modified; no container started.'; exit 0; fi
# Double-click starts a visible console so long builds and errors remain readable.
if (( ! terminal )); then
    command -v konsole >/dev/null || say_error 'Open this script in a terminal (Konsole).'
    args=(--terminal --aspect "$aspect")
    [[ "$add_steam" != no ]] || args+=(--no-steam)
    exec konsole --hold -e bash "$repo/Install-MKDSrust-Couch.sh" "${args[@]}"
fi
interactive=0
if [[ -z "$rom" ]]; then
    command -v kdialog >/dev/null || say_error 'KDialog is unavailable. Use --rom /path/to/your.nds in Konsole.'
    interactive=1
    rom=$(kdialog --title 'MKDSrust-Couch — Select your own ROM' --getopenfilename "$HOME" '*.nds|Nintendo DS ROM (*.nds)') || exit 0
    [[ -n "$rom" ]] || exit 0
    aspect=$(kdialog --title 'MKDSrust-Couch — Display' --menu 'Choose your main display' 16:10 'Steam Deck screen (16:10)' 16:9 'TV / monitor (16:9)') || exit 0
fi
rom=$(realpath -- "$rom")
[[ -f "$rom" ]] || say_error 'ROM file not found.'
# The generator has revision-specific addresses. Reject modified or other-region ROMs early.
expected=0ea8a91a0ae3e9db26337c25a6a8568f6737fa36c1e0761988c0fa0ecbf210ed
actual=$(sha256sum < "$rom"); actual=${actual%% *}
[[ "$actual" == "$expected" ]] || say_error 'Unsupported dump. This preview requires the clean Mario Kart DS USA / Australia AMCE revision 0 reference ROM. No files changed.'
if ((interactive)); then
    kdialog --title MKDSrust-Couch --yesno 'Build locally from your ROM? This downloads Ubuntu, Rust and build dependencies and can use many GB of storage. No SteamOS system packages are changed. This is an experimental preview; first guest join may need manual input.' || exit 0
fi
mkdir -p "$root/logs"
exec 9>"$root/install.lock"
flock -n 9 || say_error 'Another installation is running.'
[[ ! -e "$root/game" ]] || say_error "A build already exists at $root/game. It will not be overwritten. See docs/COUCH-INSTALLER.md for retry and update guidance."
log="$root/logs/install-$(date +%Y%m%d-%H%M%S)-$$.log"
exec > >(tee -a "$log") 2>&1
trap 'rc=$?; echo "Installation failed (exit $rc). Log: $log. Existing games were not replaced." >&2; exit "$rc"' ERR
printf 'Installing MKDSrust-Couch to %s\nLog: %s\n' "$root" "$log"
# Use a dedicated rootless Podman container. Never unlock SteamOS or use host sudo.
export DBX_CONTAINER_MANAGER=podman
if ! podman container exists "$box"; then
    distrobox create --name "$box" --image docker.io/library/ubuntu:24.04 --yes
fi
# Retain a unique staging directory so failed builds never overwrite a playable bundle.
stage=$(mktemp -d "$root/stage-XXXXXX")
cleanup() { if [[ -n "${stage:-}" && -d "$stage" ]]; then echo "Staging retained for diagnosis: $stage"; fi; }
trap cleanup EXIT
build=(distrobox enter "$box" --no-tty -- bash "$repo/couch/installer/build-in-box.sh" "$repo" "$rom" "$stage/game" "$root")
if command -v systemd-inhibit >/dev/null && systemd-inhibit --what=sleep:idle --mode=block --why='MKDSrust-Couch build' true 2>/dev/null; then
    systemd-inhibit --what=sleep:idle --mode=block --why='MKDSrust-Couch build' "${build[@]}"
else
    echo 'Keep the device awake during compilation.'
    "${build[@]}"
fi
[[ -x "$stage/game/game" && -d "$stage/game/assets" && -f "$stage/game/manifest.json" ]] || say_error 'Build did not create a complete bundle.'
mkdir -p "$stage/game/data"
cat > "$stage/game/data/settings.txt" <<SETTINGS
Renderer = GPU
Scale = 2
Layout = Combined
Widescreen = $aspect
SingleScreen = Yes
MapOverlay = Yes
MapOverlayStyle = Track
MapOverlaySize = 35
Fullscreen = Yes
SETTINGS
# Install only our own launcher scripts, not the ROM or private source workspace.
install -m 755 "$repo/couch/installer/play.sh" "$root/play-couch.sh"
install -m 755 "$repo/couch/installer/run-in-box.sh" "$root/run-in-box.sh"
install -m 644 "$repo/couch/installer/steam_shortcut.py" "$root/steam_shortcut.py"
cat > "$root/alsa-pulse.conf" <<'ALSA'
pcm.!default { type pulse }
ctl.!default { type pulse }
ALSA
mv -T -- "$stage/game" "$root/game"
rmdir "$stage"; stage=
# Ask separately before touching Steam. Failure here does not invalidate the game.
if [[ "$add_steam" != no && "$interactive" == 1 ]]; then
    if kdialog --title MKDSrust-Couch --yesno 'Add the game to Steam now? Steam must close briefly. Existing shortcuts are preserved and backed up. If several accounts are present, use the manual Add a Non-Steam Game option.'; then
        if pgrep -u "$UID" -x steam >/dev/null; then steam -shutdown || :; fi
        for ((i=0;i<30;i++)); do pgrep -u "$UID" -x steam >/dev/null || break; sleep 1; done
        if python3 "$root/steam_shortcut.py" "$root/play-couch.sh"; then
            echo 'Steam shortcut added. Open Steam again or return to Gaming Mode.'
        else
            echo "Steam shortcut not changed. Add $root/play-couch.sh manually in Steam."
        fi
    fi
fi
printf '\nInstallation complete. Launch: %s/play-couch.sh\n' "$root"
if ((interactive)); then
    kdialog --title MKDSrust-Couch --msgbox "Build complete. Return to Gaming Mode after adding the shortcut. If automatic Steam registration was skipped or failed, add this file in Steam: $root/play-couch.sh. Do not force Proton compatibility." || :
fi
