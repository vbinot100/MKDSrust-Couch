# Steam Deck installer — developer preview

This experimental installer belongs to MKDSrust-Couch, a GPL-3.0 fork of Cameron Storer's MKDSrust. It reuses the upstream Rust toolchain installer and the fork's `couch/build.sh`. It does not download the game or include ROM-derived files. It is not the upstream GUI launcher, and does not modify that launcher's installation.

## Install on Steam Deck

1. In Steam, select Power → Switch to Desktop.
2. Download and extract the **full** MKDSrust-Couch installer source archive, not the developer overlay. Keep the folder intact. Use a folder in your home directory (for example Downloads).
3. Open `Install-MKDSrust-Couch.sh` as an executable. Dolphin may ask whether to run it; if it opens in an editor or does not run, open Konsole in the extracted folder and run `bash Install-MKDSrust-Couch.sh`.
4. Select your own clean Mario Kart DS USA / Australia ROM (AMCE revision 0, the upstream reference SHA-256). Choose 16:10 for the handheld or 16:9 for a TV. Confirm the local build.
5. The console displays download and build progress. Allow substantial free disk space (20 GB is a conservative starting allowance, not a measured requirement) and internet access for Ubuntu, apt, Rust and crates. Keep the Deck connected to power. The installer attempts to inhibit sleep during the build.
6. When asked, optionally add the game to Steam. Save any other running Steam games first: Steam needs to close temporarily. If the helper cannot identify a unique local Steam account, or if you decline, use Steam's **Add a Non-Steam Game → Browse** and select `~/.local/share/MKDSrust-Couch/play-couch.sh`. Do not force Proton in the shortcut properties; enable Steam Input if needed.
7. Return to Gaming Mode. Open **MKDSrust-Couch**. The first guest join may require manual navigation once, as described in [COUCH.md](COUCH.md).

The initial build is not instant; no prebuilt Nintendo-derived executable is downloaded. The installer requires SteamOS x86_64 with rootless Podman, Distrobox, Python 3, Konsole and KDialog (the latter two for the UI). SteamOS 3.5+ ships Distrobox/Podman, but their availability and functional configuration are checked locally. Do not disable SteamOS read-only mode or run the installer as root. The installer installs apt packages only inside the dedicated Ubuntu 24.04 container. A missing host tool is reported rather than installed automatically.

## Command-line testing

```sh
bash Install-MKDSrust-Couch.sh --check
bash Install-MKDSrust-Couch.sh --rom '/home/deck/path/to/your.nds' --aspect 16:9 --no-steam
```

The first command checks host prerequisites without creating a container or changing files. The second runs the same build flow, with no GUI or Steam library edits. The launcher can then be added manually. To run the installer in an existing Konsole window with the GUI file picker, use `bash Install-MKDSrust-Couch.sh --terminal`.

## Files and recovery

- `~/.local/share/MKDSrust-Couch/game/`: local game bundle and private `data/` (settings, saves, join traces and runtime logs).
- `~/.local/share/MKDSrust-Couch/play-couch.sh`: persistent native Steam launcher; no source checkout is needed to play.
- `~/.local/share/MKDSrust-Couch/logs/`: install logs.
- `~/.local/share/MKDSrust-Couch/cache/`, `cargo-home/`, `toolchain/`: build cache and verified upstream toolchain.
- `mkdsrust-couch-build`: dedicated rootless Podman/Distrobox container. Do not remove it while using the game.

Installation stages into a fresh directory, publishes the local bundle only after a successful build, and refuses to replace an existing `game` directory. Failed staging directories are retained for diagnosis. Retry a failed initial build by running the installer again; it reuses its container and downloads. Automatic updates are not implemented. For a future manual upgrade, back up `game/data` and the whole existing game bundle before moving it aside, then install and test the new build before migrating the data. Never copy ROM-derived output into GitHub.

Steam registration is opt-in. The helper only appends a record when Steam is closed and exactly one local account directory can be identified. It preserves existing binary VDF records, creates a timestamped backup before replacing an existing `shortcuts.vdf`, and refuses unknown formats. To restore a shortcut backup, close Steam first; manual Steam registration is always available. Steam controller order may still need adjustment as in the main Couch guide.

## Validation status

- Shell syntax checked; six Python unit tests for shortcut encoding, idempotency, existing-record preservation and rejection of malformed input.
- Host install flow tested with mocked Podman/Distrobox: success, failure, retry, existing-bundle refusal, invalid ROM rejection, display settings.
- Maintainer Steam Deck: host check, dedicated container build, local Rust compilation (11m 11s reported for the release-profile build), installation, separate Steam shortcut registration and Gaming Mode gameplay succeeded using the CLI workflow.
- Complete graphical workflow, clean/factory-default Steam Deck, all controller/audio combinations and four-player performance remain to be tested.
- The current v1.5 game changes remain experimental; see [COUCH-TESTING.md](COUCH-TESTING.md).

This is a public preview, not a stable release. Do not treat the CLI smoke test as exhaustive coverage. Windows and generic Linux installs are not supported by this SteamOS-specific wrapper yet.
