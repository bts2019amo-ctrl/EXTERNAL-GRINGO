#!/usr/bin/env python3
"""Verify X bundle identity and reject legacy branding anywhere in an IPA."""
from __future__ import annotations

import plistlib
import re
import sys
import zipfile
from pathlib import Path

LEGACY_NAME = re.compile(r"external[\s_-]*system", re.IGNORECASE)
EXPECTED = "X"


def contains_legacy_name(data: bytes) -> bool:
    for encoding in ("utf-8", "utf-16le", "utf-16be"):
        text = data.decode(encoding, errors="ignore")
        if LEGACY_NAME.search(text):
            return True
    return False


def validate(ipa: Path) -> None:
    with zipfile.ZipFile(ipa) as archive:
        names = archive.namelist()
        info_paths = [
            name for name in names
            if name.startswith("Payload/") and name.endswith(".app/Info.plist")
        ]
        if len(info_paths) != 1:
            raise ValueError(f"expected one app Info.plist; found {len(info_paths)}")
        info_path = info_paths[0]
        app_prefix = info_path[:-len("Info.plist")]
        if app_prefix != "Payload/X.app/":
            raise ValueError(f"expected Payload/X.app; found {app_prefix}")

        info = plistlib.loads(archive.read(info_path))
        for key in ("CFBundleDisplayName", "CFBundleName", "CFBundleExecutable"):
            if info.get(key) != EXPECTED:
                raise ValueError(f"{key} must be X; found {info.get(key)!r}")
        executable_path = app_prefix + EXPECTED
        if executable_path not in names:
            raise ValueError("X executable is missing from Payload/X.app")

        hits = []
        for name in names:
            if LEGACY_NAME.search(name):
                hits.append(f"archive path: {name}")
                continue
            if name.endswith("/"):
                continue
            if contains_legacy_name(archive.read(name)):
                hits.append(f"archive content: {name}")
        if hits:
            raise ValueError("legacy branding remains in IPA:\n" + "\n".join(hits[:30]))

    print(f"OK IPA identity: X.app / X executable / no legacy name: {ipa}")


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {Path(sys.argv[0]).name} <ipa>", file=sys.stderr)
        return 2
    try:
        validate(Path(sys.argv[1]))
    except (OSError, ValueError, zipfile.BadZipFile) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
