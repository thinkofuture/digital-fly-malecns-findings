#!/usr/bin/env python3
"""Build the small, evidence-backed MaleCNS demo circuit.

This deliberately consumes the already verified runtime JSONL rather than the
1 GB Feather source.  The runtime manifest locks that source lineage and every
runtime file is checked before any selected edge is accepted.
"""

import argparse
import hashlib
import json
import math
import sys
from pathlib import Path


SCHEMA = "digital-fly.demo-circuit.v1"
RUNTIME_SCHEMA = "digital-fly.runtime.v1"
EXPECTED_COUNTS = {"nodes": 166700, "edges": 25582938}
REQUIRED_EDGES = (
    (16394, 24325),
    (24325, 87700),
    (87700, 532254),
    (532254, 10010),
    (10010, 804642),
)
REQUIRED_IDS = tuple(sorted({value for edge in REQUIRED_EDGES for value in edge}))
EXPECTED_INPUTS = {
    "body_annotations": "2177e246113e4cfbf1e7772ec37c6da1955ff22e8063d0b1f833101f99a9a3b2",
    "body_neurotransmitters": "95c9289220663abeb3409f3ad9e5a7f8a53f8093f5139d15502cd08da8879621",
    "connectome_weights": "e35da783d1c686b2b58b3b87cd6a403ae43bfcfba8bff28e08ef752c1a56afc1",
}


def sha256_file(path):
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def fail(message):
    raise RuntimeError(message)


def verify_runtime(runtime_dir, source_manifest):
    runtime_dir = Path(runtime_dir)
    try:
        source = json.loads(Path(source_manifest).read_text())
    except (OSError, ValueError) as error:
        fail("source manifest unreadable: %s" % error)
    if source.get("dataset", {}).get("license") != "CC BY 4.0":
        fail("source dataset license is not CC BY 4.0")
    source_runtime_ids = {
        item.get("id")
        for item in source.get("inputs", [])
        if item.get("runtime") is True
    }
    if source_runtime_ids != set(EXPECTED_INPUTS):
        fail("source manifest runtime input set is not the locked three-file set")
    manifest_path = runtime_dir / "runtime-manifest.json"
    if not manifest_path.is_file():
        fail("missing runtime-manifest.json")
    manifest = json.loads(manifest_path.read_text())
    if manifest.get("runtime_schema") != RUNTIME_SCHEMA:
        fail("unexpected runtime schema")
    if manifest.get("mode") != "full":
        fail("demo circuit requires full runtime mode")
    counts = manifest.get("counts", {})
    if {"nodes": counts.get("nodes"), "edges": counts.get("edges")} != EXPECTED_COUNTS:
        fail("runtime counts do not match the locked release")
    source_hash = sha256_file(source_manifest)
    if manifest.get("input_manifest_sha256") != source_hash:
        fail("source manifest checksum mismatch")
    if manifest.get("input_file_sha256") != EXPECTED_INPUTS:
        fail("runtime input checksum set is not the locked three-file set")
    generated = manifest.get("generated_files")
    if not isinstance(generated, dict):
        fail("runtime generated_files is missing")
    required_files = ("nodes.jsonl", "edges.jsonl")
    for name in required_files:
        expected = generated.get(name)
        path = runtime_dir / name
        if not expected or not path.is_file():
            fail("missing or unlisted runtime file: %s" % name)
        actual = sha256_file(path)
        if actual != expected:
            fail("runtime checksum mismatch: %s" % name)
    return manifest, sha256_file(manifest_path)


def verify_raw_inputs(raw_dir, source_manifest):
    """Strictly verify the three raw inputs when a mounted data dir is given."""
    raw_dir = Path(raw_dir)
    source = json.loads(Path(source_manifest).read_text())
    for item in source.get("inputs", []):
        if item.get("runtime") is not True:
            continue
        path = raw_dir / Path(item["local_path"]).name
        if not path.is_file():
            fail("missing raw runtime input: %s" % path)
        expected_bytes = item.get("bytes")
        actual_bytes = path.stat().st_size
        if actual_bytes != expected_bytes:
            fail("raw input byte count mismatch: %s" % path)
        if sha256_file(path) != item.get("sha256"):
            fail("raw input checksum mismatch: %s" % path)


def load_selected_nodes(nodes_path):
    selected = {}
    with Path(nodes_path).open("r", encoding="utf-8") as handle:
        for index, line in enumerate(handle):
            if not line.strip():
                continue
            row = json.loads(line)
            body_id = row.get("id")
            if body_id in REQUIRED_IDS:
                if body_id in selected:
                    fail("duplicate selected node: %s" % body_id)
                selected[body_id] = {
                    "body_id": body_id,
                    "runtime_index": index,
                    "instance": row.get("instance"),
                    "type": row.get("type"),
                    "superclass": row.get("superclass"),
                    "side": row.get("side"),
                    "nt": row.get("nt"),
                }
    missing = sorted(set(REQUIRED_IDS) - set(selected))
    if missing:
        fail("selected node annotations missing: %s" % missing)
    return selected


def _parse_weight(line, marker_end):
    end = marker_end
    while end < len(line) and line[end:end + 1] not in (b",", b"}"):
        end += 1
    try:
        value = float(line[marker_end:end])
    except ValueError:
        fail("invalid selected edge weight")
    if not math.isfinite(value) or value <= 0:
        fail("selected edge weight must be finite and positive")
    return value


def find_required_edges(lines, required=REQUIRED_EDGES):
    """Find exact source/target pairs without imposing a minimum weight."""
    required = tuple(required)
    markers = {
        edge: (b'"source":%d,"target":%d,"weight":' % edge)
        for edge in required
    }
    found = {}
    for line_number, raw_line in enumerate(lines, 1):
        line = raw_line if isinstance(raw_line, bytes) else raw_line.encode("utf-8")
        for edge, marker in markers.items():
            start = line.find(marker)
            if start < 0:
                continue
            if edge in found:
                fail("duplicate selected edge: %s" % (edge,))
            weight_start = start + len(marker)
            found[edge] = {"weight": _parse_weight(line, weight_start), "source_line": line_number}
    missing = [edge for edge in required if edge not in found]
    if missing:
        fail("selected runtime edges missing: %s" % (missing,))
    return found


def role_for(node):
    superclass = node.get("superclass")
    if superclass == "ol_sensory":
        return "sensory_input"
    if superclass == "vnc_motor":
        return "motor_output"
    if superclass == "descending_neuron":
        return "descending_relay"
    return "visual_relay"


def build_demo(runtime_dir, source_manifest, output):
    runtime_dir = Path(runtime_dir)
    source_manifest = Path(source_manifest)
    manifest, runtime_manifest_hash = verify_runtime(runtime_dir, source_manifest)
    nodes = load_selected_nodes(runtime_dir / "nodes.jsonl")
    with (runtime_dir / "edges.jsonl").open("rb") as edges_handle:
        selected_edges = find_required_edges(edges_handle)
    artifact_nodes = []
    for body_id in REQUIRED_IDS:
        node = dict(nodes[body_id])
        node["role"] = role_for(node)
        artifact_nodes.append(node)
    artifact_edges = []
    for source, target in REQUIRED_EDGES:
        edge = selected_edges[(source, target)]
        artifact_edges.append({
            "source_body_id": source,
            "source_runtime_index": nodes[source]["runtime_index"],
            "target_body_id": target,
            "target_runtime_index": nodes[target]["runtime_index"],
            "weight": edge["weight"],
            "delay_steps": 1,
            "source_line": edge["source_line"],
        })
    artifact = {
        "schema": SCHEMA,
        "dataset": {
            "name": "MaleCNS",
            "version": "v1.0",
            "license": "CC BY 4.0",
            "license_url": "https://creativecommons.org/licenses/by/4.0/",
        },
        "runtime": {
            "schema": manifest["runtime_schema"],
            "manifest_sha256": runtime_manifest_hash,
            "input_manifest_sha256": manifest["input_manifest_sha256"],
            "input_file_sha256": manifest["input_file_sha256"],
        },
        "assumptions": {
            "edge_weight": "official connectome weight, retained as a positive engineering input",
            "propagation_sign": "positive engineering approximation; not inferred from NT",
            "uniform_delay_steps": 1,
            "propagation_enabled": True,
            "disable_switches": ["demoCircuit.enabled=false", "synapse.enabled=false"],
        },
        "roles": {"sensory": [16394], "motor": [804642]},
        "nodes": artifact_nodes,
        "edges": artifact_edges,
        "checks": {
            "node_count": len(artifact_nodes),
            "edge_count": len(artifact_edges),
            "all_endpoints_present": True,
            "weights_are_positive": True,
            "nt_sign_mapping": "unset",
        },
    }
    output = Path(output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(artifact, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n", encoding="utf-8")
    return artifact


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runtime-dir", default="data/generated/full")
    parser.add_argument("--source-manifest", default="ETL/malecns-manifest.json")
    parser.add_argument("--raw-dir", default=None, help="also verify locked raw runtime inputs")
    parser.add_argument("--output", default="ETL/demo-circuit.json")
    args = parser.parse_args(argv)
    try:
        if args.raw_dir:
            verify_raw_inputs(args.raw_dir, args.source_manifest)
        artifact = build_demo(args.runtime_dir, args.source_manifest, args.output)
    except (OSError, ValueError, RuntimeError, json.JSONDecodeError) as error:
        print("demo-circuit: %s" % error, file=sys.stderr)
        return 1
    print("demo-circuit: %d nodes, %d edges -> %s" % (artifact["checks"]["node_count"], artifact["checks"]["edge_count"], args.output))
    return 0


if __name__ == "__main__":
    sys.exit(main())
