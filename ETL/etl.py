#!/usr/bin/env python3
"""Small, deterministic MaleCNS-to-runtime ETL.

Full mode consumes the locked v1.0 annotations, neurotransmitter annotations,
and complete connectome weights. The supplemental max-flow archive is
evidence-only and is never read by the runtime graph ETL. The ETL does not
invent cell classes or synaptic signs; fields not present in the inputs remain
null or absent.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import struct
import sys
import tarfile
import tempfile
import heapq
from pathlib import Path
from typing import Any, Iterable

ETL_VERSION = "digital-fly.etl.v1"
ROOT = Path(__file__).resolve().parents[1]
SCHEMA_PATH = Path(__file__).with_name("runtime-schema.json")


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def compact_json(value: Any) -> str:
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def read_json(path: Path) -> Any:
    with path.open(encoding="utf-8") as stream:
        return json.load(stream)


def verify_input(entry: dict[str, Any], raw_dir: Path) -> Path:
    path = ROOT / entry["local_path"] if not Path(entry["local_path"]).is_absolute() else Path(entry["local_path"])
    if raw_dir != ROOT / "data/raw":
        path = raw_dir / Path(entry["local_path"]).name
    if not path.is_file():
        raise RuntimeError(f"missing raw input: {path} (obtain it with ETL/fetch.py)")
    actual_bytes = path.stat().st_size
    if actual_bytes != entry["bytes"]:
        raise RuntimeError(f"byte-size mismatch for {entry['id']}: expected {entry['bytes']}, got {actual_bytes}")
    actual_hash = sha256_file(path)
    if actual_hash != entry["sha256"]:
        raise RuntimeError(f"SHA-256 mismatch for {entry['id']}: expected {entry['sha256']}, got {actual_hash}")
    return path


def normalize_nodes(rows: Iterable[dict[str, Any]]) -> tuple[list[dict[str, Any]], dict[str, int]]:
    nodes: dict[int, dict[str, Any]] = {}
    duplicate_ids = 0
    raw_rows = 0
    excluded_glia = 0
    missing_type = 0
    missing_status = 0
    missing_annotation = 0
    for row in rows:
        raw_rows += 1
        superclass = row.get("superclass")
        if superclass is None or str(superclass).lower() == "glia":
            if superclass is None:
                missing_annotation += 1
            excluded_glia += 1
            continue
        node_id = int(row["bodyId"] if "bodyId" in row else row["id"])
        if node_id in nodes:
            duplicate_ids += 1
            continue
        instance = row.get("instance")
        cell_type = row.get("type")
        if cell_type is None:
            missing_type += 1
        if row.get("status") is None:
            missing_status += 1
        # Root-side labels are authoritative for R1-R6; soma-side is the
        # fallback for all other cells.  Keep a deterministic fallback if a
        # selected value is null.
        root_side = row.get("rootSide")
        soma_side = row.get("somaSide")
        use_root = isinstance(cell_type, str) and (cell_type == "R1-R6" or cell_type.startswith("R1-R6"))
        side = root_side if use_root else soma_side
        if side is None:
            side = soma_side if use_root else root_side
        nodes[node_id] = {
            "id": node_id,
            "instance": instance,
            "type": cell_type,
            "superclass": str(superclass),
            "side": side,
            "nt": row.get("nt", {"consensus_nt": None, "predicted_nt": None,
                                  "predicted_nt_confidence": None}),
        }
    ordered = [nodes[node_id] for node_id in sorted(nodes)]
    return ordered, {
        "raw_annotation_rows": raw_rows,
        "excluded_glia_rows": excluded_glia,
        "duplicate_node_ids": duplicate_ids,
        "missing_optional_type": missing_type,
        "missing_status": missing_status,
        "missing_annotation_count": missing_annotation + missing_type + missing_status,
    }


def normalize_edges(rows: Iterable[dict[str, Any]], node_ids: set[int]) -> tuple[list[dict[str, Any]], dict[str, int]]:
    merged: dict[tuple[int, int], dict[str, Any]] = {}
    duplicate_edges = 0
    orphan_edges = 0
    invalid_weights = 0
    for row in rows:
        source = int(row.get("source", row.get("pre", row.get("pre_root_id"))))
        target = int(row.get("target", row.get("post", row.get("post_root_id"))))
        weight = float(row.get("weight", row.get("score", 0.0)))
        if not math.isfinite(weight) or weight <= 0:
            invalid_weights += 1
            continue
        if source not in node_ids or target not in node_ids:
            orphan_edges += 1
            continue
        key = (source, target)
        sensory = str(row.get("sensory", "visual"))
        motor = str(row.get("motor", row.get("motor_domain", "unknown")))
        if key in merged:
            duplicate_edges += 1
            merged[key]["weight"] = max(merged[key]["weight"], weight)
            if motor not in merged[key]["motor_domains"]:
                merged[key]["motor_domains"].append(motor)
                merged[key]["motor_domains"].sort()
        else:
            merged[key] = {"source": source, "target": target, "weight": weight,
                           "sensory": sensory, "motor_domains": [motor]}
    return [merged[key] for key in sorted(merged)], {
        "duplicate_edges": duplicate_edges,
        "orphan_edge_endpoints": orphan_edges,
        "invalid_weight_count": invalid_weights,
    }


def fixture_data() -> tuple[list[dict[str, Any]], list[dict[str, Any]], dict[str, Any]]:
    fixture = read_json(Path(__file__).with_name("fixture.json"))
    nodes, node_checks = normalize_nodes(fixture["nodes"])
    edges, edge_checks = normalize_edges(fixture["edges"], {node["id"] for node in nodes})
    checks = {**node_checks, **edge_checks, "fixture": True}
    return nodes, edges, checks


def full_data(manifest: dict[str, Any], raw_dir: Path) -> tuple[list[dict[str, Any]], Path, dict[str, Any], dict[str, str]]:
    entries = {entry["id"]: entry for entry in manifest["inputs"]}
    annotations_path = verify_input(entries["body_annotations"], raw_dir)
    nt_path = verify_input(entries["body_neurotransmitters"], raw_dir)
    weights_path = verify_input(entries["connectome_weights"], raw_dir)
    try:
        import pyarrow as pa
        import pyarrow.feather as feather
        import pyarrow.ipc as ipc
    except ImportError as exc:
        raise RuntimeError("full ETL requires pyarrow; install ETL/requirements.txt") from exc

    columns = ["bodyId", "instance", "somaSide", "superclass", "type", "rootSide", "status"]
    table = feather.read_table(annotations_path, columns=columns)
    nodes, node_checks = normalize_nodes(table.to_pylist())
    node_ids = {node["id"] for node in nodes}
    # NT is a small annotation table. Keep one deterministic best-confidence
    # record per body; no NT value is mapped to an excitatory/inhibitory sign.
    nt_by_body: dict[int, dict[str, Any]] = {}
    with pa.memory_map(str(nt_path), "r") as source:
        reader = ipc.open_file(source)
        for batch_index in range(reader.num_record_batches):
            batch = reader.get_batch(batch_index)
            body = batch["body"].to_pylist()
            consensus = batch["consensus_nt"].to_pylist()
            predicted = batch["predicted_nt"].to_pylist()
            confidence = batch["predicted_nt_confidence"].to_pylist()
            for body_id, consensus_nt, predicted_nt, score in zip(body, consensus, predicted, confidence):
                body_id = int(body_id)
                if body_id not in node_ids:
                    continue
                score_value = float(score) if score is not None else None
                old = nt_by_body.get(body_id)
                old_score = old["predicted_nt_confidence"] if old else None
                if old is None or (score_value is not None and (old_score is None or score_value > old_score)):
                    nt_by_body[body_id] = {"consensus_nt": consensus_nt, "predicted_nt": predicted_nt,
                                           "predicted_nt_confidence": score_value}
    null_nt = {"consensus_nt": None, "predicted_nt": None, "predicted_nt_confidence": None}
    for node in nodes:
        node["nt"] = nt_by_body.get(node["id"], null_nt.copy())
    checks = {**node_checks, "fixture": False, "nt_rows": len(nt_by_body),
              "missing_nt_count": sum(1 for node in nodes if node["nt"]["predicted_nt"] is None)}
    # Only files actually verified and consumed by the runtime belong in its
    # provenance. The max-flow archive is evidence-only (see the source
    # manifest) and is intentionally excluded here.
    hashes = {entry_id: entries[entry_id]["sha256"] for entry_id in
              ("body_annotations", "body_neurotransmitters", "connectome_weights")}
    return nodes, weights_path, checks, hashes


def weight_runs(weights_path: Path, node_ids: set[int], run_dir: Path) -> tuple[list[Path], dict[str, int]]:
    """Filter/sort Arrow batches into compact binary runs, never whole-table Python dicts."""
    import pyarrow as pa
    import pyarrow.ipc as ipc
    run_dir.mkdir(parents=True, exist_ok=True)
    runs: list[Path] = []
    raw_rows = retained_rows = invalid_weights = orphan_edges = 0
    weight_min: int | None = None
    weight_max: int | None = None
    weight_sum = 0
    with pa.memory_map(str(weights_path), "r") as source:
        reader = ipc.open_file(source)
        for batch_index in range(reader.num_record_batches):
            batch = reader.get_batch(batch_index)
            pre = batch["body_pre"].to_pylist()
            post = batch["body_post"].to_pylist()
            weights = batch["weight"].to_pylist()
            raw_rows += batch.num_rows
            values: list[tuple[int, int, int]] = []
            for source_id, target_id, weight in zip(pre, post, weights):
                source_id, target_id, weight = int(source_id), int(target_id), int(weight)
                if source_id not in node_ids or target_id not in node_ids:
                    orphan_edges += 1
                    continue
                if weight <= 0:
                    invalid_weights += 1
                    continue
                values.append((source_id, target_id, weight))
            if not values:
                continue
            values.sort()
            retained_rows += len(values)
            for _, _, weight in values:
                weight_min = weight if weight_min is None else min(weight_min, weight)
                weight_max = weight if weight_max is None else max(weight_max, weight)
                weight_sum += weight
            run_path = run_dir / f"run-{batch_index:04d}.bin"
            with run_path.open("wb") as stream:
                for source_id, target_id, weight in values:
                    stream.write(struct.pack("<QQq", source_id, target_id, weight))
            runs.append(run_path)
    return runs, {"raw_weight_rows": raw_rows, "retained_weight_rows": retained_rows,
                  "orphan_edge_endpoints": orphan_edges, "invalid_weight_count": invalid_weights,
                  "weight_min": weight_min, "weight_max": weight_max, "weight_sum": weight_sum}


def merged_weights(runs: list[Path]) -> Iterable[tuple[int, int, int, int]]:
    handles = [path.open("rb") for path in runs]
    heap: list[tuple[int, int, int, int]] = []
    previous_key: tuple[int, int] | None = None
    try:
        for index, handle in enumerate(handles):
            block = handle.read(24)
            if block:
                source_id, target_id, weight = struct.unpack("<QQq", block)
                heapq.heappush(heap, (source_id, target_id, weight, index))
        while heap:
            source_id, target_id, weight, index = heapq.heappop(heap)
            block = handles[index].read(24)
            if block:
                next_source, next_target, next_weight = struct.unpack("<QQq", block)
                heapq.heappush(heap, (next_source, next_target, next_weight, index))
            key = (source_id, target_id)
            duplicate = int(key == previous_key)
            previous_key = key
            yield source_id, target_id, weight, duplicate
    finally:
        for handle in handles:
            handle.close()


def write_full_runtime(output: Path, nodes: list[dict[str, Any]], weights_path: Path, checks: dict[str, Any],
                       source_manifest: Path, input_hashes: dict[str, str]) -> None:
    schema = read_json(SCHEMA_PATH)
    if schema.get("schema_version") != "digital-fly.runtime.v1" or schema.get("byte_order") != "little-endian":
        raise RuntimeError("runtime schema check failed: version or byte order is not locked")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="digital-fly-weight-runs-") as temp:
        runs, weight_checks = weight_runs(weights_path, {node["id"] for node in nodes}, Path(temp))
        node_index = {node["id"]: index for index, node in enumerate(nodes)}
        edge_file = output / "edges.jsonl"
        indptr = [0]
        edge_count = duplicate_edges = 0
        current = merged_weights(runs)
        edge = next(current, None)
        with edge_file.open("w", encoding="utf-8", newline="\n") as stream, \
             (output / "csr.indices.i64le").open("wb") as indices_stream, \
             (output / "csr.weights.f64le").open("wb") as weights_stream:
            for node in nodes:
                while edge is not None and edge[0] == node["id"]:
                    source_id, target_id, weight, duplicate = edge
                    duplicate_edges += duplicate
                    stream.write(compact_json({"source": source_id, "target": target_id,
                                               "weight": float(weight), "sensory": None,
                                               "motor_domains": []}) + "\n")
                    indices_stream.write(struct.pack("<q", node_index[target_id]))
                    weights_stream.write(struct.pack("<d", float(weight)))
                    edge_count += 1
                    edge = next(current, None)
                indptr.append(edge_count)
            if edge is not None:
                raise RuntimeError(f"edge source {edge[0]} is absent from sorted node stream")
        with (output / "nodes.jsonl").open("w", encoding="utf-8", newline="\n") as stream:
            for node in nodes:
                stream.write(compact_json(node) + "\n")
        with (output / "csr.indptr.i64le").open("wb") as stream:
            for value in indptr:
                stream.write(struct.pack("<q", value))
        checks = {**checks, **weight_checks, "node_count": len(nodes), "edge_count": edge_count,
                  "duplicate_edges": duplicate_edges, "isolated_node_count": sum(1 for i in range(len(indptr) - 1)
                                                                                     if indptr[i] == indptr[i + 1]),
                  "published_neuron_count": 166691, "release_retained_neuron_count": 166700,
                  "published_count_covered": len(nodes) == 166700,
                  "expected_edge_count": 25582938,
                  "expected_weight_min": 1,
                  "expected_weight_max": 2591,
                  "expected_weight_sum": 124177617,
                  "all_checks_pass": len(nodes) == 166700 and edge_count == 25582938 and
                  duplicate_edges == 0 and weight_checks["invalid_weight_count"] == 0 and
                  weight_checks["retained_weight_rows"] == edge_count and
                  weight_checks["weight_min"] == 1 and weight_checks["weight_max"] == 2591 and
                  weight_checks["weight_sum"] == 124177617}
        source_hash = sha256_file(source_manifest)
        generated = ["nodes.jsonl", "edges.jsonl", "csr.indptr.i64le", "csr.indices.i64le", "csr.weights.f64le"]
        runtime_manifest = {"runtime_schema": "digital-fly.runtime.v1", "runtime_schema_sha256": sha256_file(SCHEMA_PATH),
                            "etl_version": ETL_VERSION, "mode": "full", "byte_order": "little-endian",
                            "input_manifest_sha256": source_hash, "input_file_sha256": input_hashes,
                            "counts": {"nodes": len(nodes), "edges": edge_count,
                                       "isolated_nodes": checks["isolated_node_count"]},
                            "generated_files": {name: sha256_file(output / name) for name in generated}}
        (output / "runtime-manifest.json").write_text(compact_json(runtime_manifest) + "\n", encoding="utf-8")
        (output / "report.json").write_text(compact_json({"etl_version": ETL_VERSION, "mode": "full", "checks": checks,
          "parameters": {"node_filter": "superclass != glia", "edge_source": "MaleCNS connectome weights",
                          "weight_filter": "positive official table weights", "duplicate_policy": "reject"}}) + "\n", encoding="utf-8")
        lines = "".join(f"{name} SHA-256: {value}\n" for name, value in sorted(input_hashes.items()))
        (output / "attribution.txt").write_text("Digital Fly runtime input attribution\nSource: MaleCNS v1.0, released 2026-06-08, CC BY 4.0.\n"
          f"Input manifest SHA-256: {source_hash}\n" + lines + "Runtime edges come only from the official connectome weights table.\n", encoding="utf-8")
    if not checks["all_checks_pass"]:
        raise RuntimeError("ETL validation failed; inspect report.json")


def write_runtime(output: Path, nodes: list[dict[str, Any]], edges: list[dict[str, Any]], checks: dict[str, Any],
                  source_manifest: Path, input_hashes: dict[str, str], mode: str) -> dict[str, Any]:
    schema = read_json(SCHEMA_PATH)
    if schema.get("schema_version") != "digital-fly.runtime.v1" or schema.get("byte_order") != "little-endian":
        raise RuntimeError("runtime schema check failed: version or byte order is not locked")
    output.mkdir(parents=True, exist_ok=True)
    node_index = {node["id"]: index for index, node in enumerate(nodes)}
    node_file = output / "nodes.jsonl"
    edge_file = output / "edges.jsonl"
    with node_file.open("w", encoding="utf-8", newline="\n") as stream:
        for node in nodes:
            stream.write(compact_json(node) + "\n")
    with edge_file.open("w", encoding="utf-8", newline="\n") as stream:
        for edge in edges:
            edge["motor_domains"] = sorted(edge["motor_domains"])
            stream.write(compact_json(edge) + "\n")

    indptr = [0]
    indices: list[int] = []
    weights: list[float] = []
    by_source: dict[int, list[dict[str, Any]]] = {}
    for edge in edges:
        by_source.setdefault(edge["source"], []).append(edge)
    for node in nodes:
        for edge in by_source.get(node["id"], []):
            indices.append(node_index[edge["target"]])
            weights.append(edge["weight"])
        indptr.append(len(indices))
    binary_files = {"csr.indptr.i64le": ("<q", indptr),
                    "csr.indices.i64le": ("<q", indices),
                    "csr.weights.f64le": ("<d", weights)}
    for name, (fmt, values) in binary_files.items():
        with (output / name).open("wb") as stream:
            for value in values:
                stream.write(struct.pack(fmt, value))

    source_manifest_hash = sha256_file(source_manifest)
    generated_names = ["nodes.jsonl", "edges.jsonl", *binary_files]
    runtime_manifest = {
        "runtime_schema": "digital-fly.runtime.v1",
        "runtime_schema_sha256": sha256_file(SCHEMA_PATH),
        "etl_version": ETL_VERSION,
        "mode": mode,
        "byte_order": "little-endian",
        "input_manifest_sha256": source_manifest_hash,
        "input_file_sha256": input_hashes,
        "counts": {"nodes": len(nodes), "edges": len(edges),
                    "isolated_nodes": sum(1 for node in nodes if not by_source.get(node["id"]))},
        "generated_files": {name: sha256_file(output / name) for name in generated_names},
    }
    with (output / "runtime-manifest.json").open("w", encoding="utf-8", newline="\n") as stream:
        stream.write(compact_json(runtime_manifest) + "\n")

    checks = dict(checks)
    published_count_covered = checks.get("fixture", False) or len(nodes) >= 166691
    checks.update({"node_count": len(nodes), "edge_count": len(edges),
                   "published_neuron_count": 166691,
                   "isolated_node_count": runtime_manifest["counts"]["isolated_nodes"],
                   "published_count_covered": published_count_covered,
                   "all_checks_pass": (checks.get("duplicate_node_ids", 0) == 0 and
                                       checks.get("orphan_edge_endpoints", 0) == 0 and
                                       checks.get("invalid_weight_count", 0) == 0 and
                                       published_count_covered)})
    with (output / "report.json").open("w", encoding="utf-8", newline="\n") as stream:
        stream.write(compact_json({"etl_version": ETL_VERSION, "mode": mode, "checks": checks,
                                   "parameters": {"node_filter": "superclass != glia",
                                                  "edge_source": "visual maxflow motor=fl,wm",
                                                  "weight_filter": "finite and > 0",
                                                  "duplicate_policy": "max weight, union motor_domains"}}) + "\n")
    input_lines = "".join(f"{name} SHA-256: {value}\n" for name, value in sorted(input_hashes.items()))
    attribution = ("Digital Fly runtime input attribution\n"
                   "Source: MaleCNS v1.0, released 2026-06-08, CC BY 4.0.\n"
                   f"Input manifest SHA-256: {source_manifest_hash}\n"
                   + input_lines
                   + "The runtime contains derived neuron annotations and visual sensorimotor max-flow edges.\n"
                   + "No non-commercial-only source is included in the runtime.\n")
    (output / "attribution.txt").write_text(attribution, encoding="utf-8", newline="\n")
    return runtime_manifest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("fixture", "full"))
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--raw-dir", type=Path, default=ROOT / "data/raw")
    parser.add_argument("--manifest", type=Path, default=Path(__file__).with_name("malecns-manifest.json"))
    args = parser.parse_args()
    try:
        if args.mode == "fixture":
            nodes, edges, checks = fixture_data()
            hashes = {"fixture": sha256_file(Path(__file__).with_name("fixture.json"))}
            write_runtime(args.output, nodes, edges, checks, SCHEMA_PATH, hashes, args.mode)
        else:
            manifest = read_json(args.manifest)
            raw_dir = args.raw_dir.resolve()
            nodes, weights_path, checks, hashes = full_data(manifest, raw_dir)
            write_full_runtime(args.output, nodes, weights_path, checks, args.manifest, hashes)
        report = read_json(args.output / "report.json")
        if not report["checks"]["all_checks_pass"]:
            raise RuntimeError("ETL validation failed; inspect report.json")
        print(compact_json(report["checks"]))
        return 0
    except (OSError, RuntimeError, KeyError, ValueError, tarfile.TarError) as exc:
        print(f"etl: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
