#!/usr/bin/env python3
import hashlib
import json
import tempfile
import unittest
from pathlib import Path

from demo_circuit import find_required_edges, verify_raw_inputs, verify_runtime


class DemoCircuitTests(unittest.TestCase):
    def test_low_weight_edges_are_not_filtered(self):
        lines = [
            b'{"source":16394,"target":24325,"weight":63.0}',
            b'{"source":24325,"target":87700,"weight":1.0}',
            b'{"source":87700,"target":532254,"weight":5.0}',
            b'{"source":532254,"target":10010,"weight":34.0}',
            b'{"source":10010,"target":804642,"weight":20.0}',
        ]
        found = find_required_edges(lines)
        self.assertEqual([found[pair]["weight"] for pair in ((16394, 24325), (24325, 87700), (87700, 532254), (532254, 10010), (10010, 804642))], [63.0, 1.0, 5.0, 34.0, 20.0])

    def test_missing_edge_fails(self):
        with self.assertRaises(RuntimeError):
            find_required_edges([b'{"source":24325,"target":87700,"weight":1.0}'])

    def test_tampered_runtime_file_fails_before_extraction(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            nodes = b'{"id":1}\n'
            edges = b'{}\n'
            (root / "nodes.jsonl").write_bytes(nodes)
            (root / "edges.jsonl").write_bytes(edges)
            source = Path("ETL/malecns-manifest.json").resolve()
            source_hash = hashlib.sha256(source.read_bytes()).hexdigest()
            manifest = {
                "runtime_schema": "digital-fly.runtime.v1",
                "mode": "full",
                "counts": {"nodes": 166700, "edges": 25582938},
                "input_manifest_sha256": source_hash,
                "input_file_sha256": {
                    "body_annotations": "2177e246113e4cfbf1e7772ec37c6da1955ff22e8063d0b1f833101f99a9a3b2",
                    "body_neurotransmitters": "95c9289220663abeb3409f3ad9e5a7f8a53f8093f5139d15502cd08da8879621",
                    "connectome_weights": "e35da783d1c686b2b58b3b87cd6a403ae43bfcfba8bff28e08ef752c1a56afc1",
                },
                "generated_files": {
                    "nodes.jsonl": hashlib.sha256(nodes).hexdigest(),
                    "edges.jsonl": hashlib.sha256(edges).hexdigest(),
                },
            }
            (root / "runtime-manifest.json").write_text(json.dumps(manifest))

            # A valid locked manifest passes before the deliberate tamper.
            verify_runtime(root, source)
            (root / "nodes.jsonl").write_text('{"id":2}\n')
            with self.assertRaisesRegex(RuntimeError, "runtime checksum mismatch: nodes.jsonl"):
                verify_runtime(root, source)

    def test_tampered_raw_input_fails(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            raw = root / "body.feather"
            raw.write_bytes(b"locked")
            source = root / "source.json"
            source.write_text(json.dumps({
                "dataset": {"license": "CC BY 4.0"},
                "inputs": [{
                    "id": "body_annotations",
                    "runtime": True,
                    "local_path": "data/raw/body.feather",
                    "bytes": 6,
                    "sha256": hashlib.sha256(b"different").hexdigest(),
                }],
            }))
            with self.assertRaises(RuntimeError):
                verify_raw_inputs(root, source)


if __name__ == "__main__":
    unittest.main()
