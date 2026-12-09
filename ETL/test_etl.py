#!/usr/bin/env python3
import hashlib
import json
import subprocess
import sys
import tempfile
import unittest
from unittest import mock
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ETL = ROOT / "ETL/etl.py"
sys.path.insert(0, str(ROOT / "ETL"))
from etl import verify_input


def file_hashes(directory: Path) -> dict[str, str]:
    names = ("nodes.jsonl", "edges.jsonl", "csr.indptr.i64le", "csr.indices.i64le", "csr.weights.f64le", "runtime-manifest.json")
    result = {}
    for name in names:
        result[name] = hashlib.sha256((directory / name).read_bytes()).hexdigest()
    return result


class EtlTest(unittest.TestCase):
    def test_fixture_is_deterministic_and_validated(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            a, b = root / "a", root / "b"
            for output in (a, b):
                subprocess.run([sys.executable, str(ETL), "fixture", "--output", str(output)], check=True, cwd=ROOT)
            self.assertEqual(file_hashes(a), file_hashes(b))
            report = json.loads((a / "report.json").read_text(encoding="utf-8"))
            self.assertTrue(report["checks"]["all_checks_pass"])
            self.assertEqual(report["checks"]["node_count"], 4)
            self.assertEqual(report["checks"]["edge_count"], 3)
            self.assertEqual(report["checks"]["isolated_node_count"], 1)

    def test_checksum_mismatch_is_rejected_before_parse(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "input.bin"
            path.write_bytes(b"wrong")
            entry = {"id": "fixture", "local_path": "input.bin", "bytes": 5, "sha256": "0" * 64}
            with self.assertRaises(RuntimeError):
                verify_input(entry, Path(temp))


if __name__ == "__main__":
    unittest.main()
