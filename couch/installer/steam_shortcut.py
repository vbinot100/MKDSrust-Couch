#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Append a single Steam shortcut, preserving existing binary VDF records.
Run only after Steam exits. No third-party Python modules or network requests.
"""
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import time
import zlib
from pathlib import Path

HEADER = b"\x00shortcuts\x00"
NAME = "MKDSrust-Couch"


def read_cstring(raw, p):
    end = raw.index(b"\0", p)
    return raw[p:end], end + 1


def read_object(raw, p, depth=0):
    if depth > 64:
        raise ValueError("VDF nesting too deep")
    entries = []
    while True:
        start = p
        kind = raw[p]
        p += 1
        if kind == 8:
            return entries, p
        key, p = read_cstring(raw, p)
        if kind == 0:
            value, p = read_object(raw, p, depth + 1)
        elif kind == 1:
            value, p = read_cstring(raw, p)
        elif kind in (2, 3, 4, 6):
            value = raw[p:p + 4]
            p += 4
        elif kind in (7, 10):
            value = raw[p:p + 8]
            p += 8
        else:
            raise ValueError(f"Unsupported VDF field type {kind}; no changes made")
        if p > len(raw):
            raise ValueError("Truncated VDF")
        entries.append((key, kind, value, start, p))


def parse(raw):
    if not raw.startswith(HEADER):
        raise ValueError("Unexpected shortcuts.vdf header")
    entries, end = read_object(raw, len(HEADER))
    if raw[end:] not in (b"", b"\x08"):
        raise ValueError("Unexpected VDF trailer")
    keys = [e[0] for e in entries]
    if any(e[1] != 0 or not e[0].isdigit() for e in entries) or len(set(keys)) != len(keys):
        raise ValueError("Unexpected shortcut entries")
    return entries, end


def string(key, value):
    return b"\x01" + key.encode() + b"\0" + os.fsencode(value) + b"\0"


def number(key, value):
    return b"\x02" + key.encode() + b"\0" + struct.pack("<I", value)


def add_shortcut(raw, launcher):
    entries, end = parse(raw)
    if any(c in str(launcher) for c in ('"', '\n', '\r', '\0')):
        raise ValueError("Unsupported characters in launcher path")
    exe = f'"{launcher}"'
    appid = zlib.crc32(os.fsencode(exe + NAME)) | 0x80000000
    for _, _, fields, _, _ in entries:
        values = {k.lower(): (kind, v) for k, kind, v, _, _ in fields}
        existing = values.get(b"exe", (None, b""))
        if existing[0] == 1 and existing[1].strip(b'"') == os.fsencode(launcher):
            return raw
        if values.get(b"appid") == (2, struct.pack("<I", appid)):
            raise ValueError("Shortcut AppID collision; use Steam's manual add option")
    index = max((int(e[0]) for e in entries), default=-1) + 1
    rec = b"\x00" + str(index).encode() + b"\0"
    rec += number("appid", appid)
    for key, value in [("AppName", NAME), ("Exe", exe), ("StartDir", f'"{launcher.parent}"'),
                       ("icon", ""), ("ShortcutPath", ""), ("LaunchOptions", "")]:
        rec += string(key, value)
    for key, value in [("IsHidden", 0), ("AllowDesktopConfig", 1), ("AllowOverlay", 1),
                       ("OpenVR", 0), ("Devkit", 0), ("DevkitOverrideAppID", 0), ("LastPlayTime", 0)]:
        rec += number(key, value)
    rec += string("DevkitGameID", "") + string("FlatpakAppID", "") + b"\x00tags\x00\x08\x08"
    result = raw[:end - 1] + rec + raw[end - 1:]
    new, _ = parse(result)
    if len(new) != len(entries) + 1:
        raise ValueError("Shortcut verification failed")
    return result


def ensure_steam_closed():
    result = subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "steam"],
                            stdout=subprocess.DEVNULL, check=False)
    if result.returncode != 1:
        raise RuntimeError("Steam must be completely closed")


def steam_configs(home):
    result = set()
    for root in (home / ".local/share/Steam", home / ".steam/steam", home / ".steam/root"):
        for p in (root / "userdata").glob("*/config"):
            if p.parent.name.isdigit() and p.is_dir():
                result.add(p.resolve())
    return sorted(result)


def main():
    if len(sys.argv) != 2:
        raise ValueError("Usage: steam_shortcut.py /path/to/play-couch.sh")
    launcher = Path(sys.argv[1]).resolve(strict=True)
    if not launcher.is_file() or not os.access(launcher, os.X_OK):
        raise ValueError("Missing executable launcher")
    ensure_steam_closed()
    configs = steam_configs(Path.home())
    if len(configs) != 1:
        raise ValueError("No unique Steam account found; use Add a Non-Steam Game manually")
    path = configs[0] / "shortcuts.vdf"
    if path.is_symlink():
        raise ValueError("Unexpected symlink in shortcut file")
    existed = path.exists()
    original = path.read_bytes() if existed else HEADER + b"\x08\x08"
    updated = add_shortcut(original, launcher)
    if updated == original:
        print("Shortcut already registered")
        return
    temp = None
    try:
        with tempfile.NamedTemporaryFile(dir=path.parent, prefix=".couch-shortcut-", delete=False) as f:
            temp = Path(f.name)
            f.write(updated)
            f.flush()
            os.fsync(f.fileno())
        if existed:
            backup = path.with_name(f"shortcuts.vdf.couch-backup-{time.time_ns()}")
            shutil.copy2(path, backup)
            shutil.copymode(path, temp)
            print(f"Backup: {backup}")
        ensure_steam_closed()
        if path.exists() != existed or (existed and path.read_bytes() != original):
            raise RuntimeError("Steam shortcuts changed during setup; no changes made")
        os.replace(temp, path)
        print(f"Added {NAME} to {path}")
    finally:
        if temp is not None:
            temp.unlink(missing_ok=True)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, IndexError, RuntimeError) as error:
        print(f"Steam shortcut not changed: {error}", file=sys.stderr)
        sys.exit(1)
