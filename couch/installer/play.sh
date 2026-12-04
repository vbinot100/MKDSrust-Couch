#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:$PATH" DBX_CONTAINER_MANAGER=podman
# Steam's host libraries must not leak into the Ubuntu game.
unset LD_PRELOAD LD_LIBRARY_PATH
exec distrobox enter mkdsrust-couch-build --no-tty -- bash "$root/run-in-box.sh" "$root" "$@"
