#!/usr/bin/env python3
"""Fetch exactly the files named by the locked input manifest."""
from __future__ import annotations

import argparse
import hashlib
import json
import urllib.request
from pathlib import Path


def digest(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", type=Path, default=Path(__file__).with_name("malecns-manifest.json"))
    parser.add_argument("--raw-dir", type=Path, default=Path("data/raw"))
    parser.add_argument("--force", action="store_true", help="replace an existing file only after checksum verification")
    args = parser.parse_args()
    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    args.raw_dir.mkdir(parents=True, exist_ok=True)
    for entry in manifest["inputs"]:
        destination = args.raw_dir / Path(entry["local_path"]).name
        if destination.exists() and not args.force:
            if destination.stat().st_size == entry["bytes"] and digest(destination) == entry["sha256"]:
                print(f"verified {destination}")
                continue
            raise SystemExit(f"refusing to overwrite mismatched file: {destination}; use --force")
        print(f"downloading {entry['id']} ({entry['bytes']} bytes)")
        with urllib.request.urlopen(entry["url"]) as response, destination.open("wb") as stream:
            while block := response.read(1024 * 1024):
                stream.write(block)
        if destination.stat().st_size != entry["bytes"] or digest(destination) != entry["sha256"]:
            raise SystemExit(f"checksum verification failed after download: {destination}")
        print(f"verified {destination}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
