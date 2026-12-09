#!/usr/bin/env python3
"""Check that runtime provenance is limited to the licensed MaleCNS inputs."""
from __future__ import annotations

import argparse
import json
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--runtime", type=Path, required=True)
    args = parser.parse_args()
    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    if manifest["dataset"]["license"] != "CC BY 4.0":
        raise SystemExit("license check failed: dataset is not CC BY 4.0")
    forbidden = ("flywire", "cc by-nc", "cc-by-nc")
    for entry in manifest["inputs"]:
        text = json.dumps(entry, sort_keys=True).lower()
        if any(token in text for token in forbidden):
            raise SystemExit(f"license check failed: forbidden source in {entry['id']}")
    runtime_manifest = json.loads((args.runtime / "runtime-manifest.json").read_text(encoding="utf-8"))
    if runtime_manifest["input_manifest_sha256"] != _sha256(args.manifest):
        raise SystemExit("license check failed: runtime is not tied to the supplied manifest")
    runtime_ids = set(runtime_manifest.get("input_file_sha256", {}))
    runtime_entries = {entry["id"]: entry for entry in manifest["inputs"] if entry.get("runtime") is True}
    if runtime_ids != set(runtime_entries):
        raise SystemExit("license check failed: runtime provenance includes a non-runtime or missing input")
    for entry_id, entry in runtime_entries.items():
        if runtime_manifest["input_file_sha256"].get(entry_id) != entry["sha256"]:
            raise SystemExit(f"license check failed: runtime checksum mismatch for {entry_id}")
    attribution = (args.runtime / "attribution.txt").read_text(encoding="utf-8").lower()
    if "malecns" not in attribution or "cc by 4.0" not in attribution:
        raise SystemExit("license check failed: missing MaleCNS CC BY attribution")
    print("license isolation: PASS (MaleCNS CC BY 4.0 only)")
    return 0


def _sha256(path: Path) -> str:
    import hashlib
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


if __name__ == "__main__":
    raise SystemExit(main())
