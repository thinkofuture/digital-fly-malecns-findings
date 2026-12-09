#!/usr/bin/env python3
"""Map MaleCNS R1-R6 photoreceptors onto optic-lobe hex columns.

R1-R6 have no assignedOlHex. L1 cells do. Each photoreceptor inherits the
hex of its strongest R→L1 edge in the locked CSR. Hex-to-angle conversion is
an engineering visual-field layout using a literature 5° interommatidial
scale; it is not a published MaleCNS pixel-to-ommatidium calibration.

This writes a sidecar next to the runtime. It does not rewrite CSR or
nodes.jsonl.
"""

from __future__ import annotations

import argparse
import array
import json
import math
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
SCHEMA = "digital-fly.m18.lattice.v1"
INTEROMMATIDIAL_RAD = math.radians(5.0)
EYE_CENTER_AZIMUTH_RAD = math.radians(90.0)
SQRT3_OVER_2 = math.sqrt(3.0) / 2.0


def sha256_file(path: Path) -> str:
    import hashlib
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def read_i64le(path: Path) -> array.array:
    values = array.array("q")
    values.frombytes(path.read_bytes())
    if values.itemsize != 8:
        raise RuntimeError(f"{path} i64le itemsize is {values.itemsize}")
    return values


def read_f64le(path: Path) -> array.array:
    values = array.array("d")
    values.frombytes(path.read_bytes())
    if values.itemsize != 8:
        raise RuntimeError(f"{path} f64le itemsize is {values.itemsize}")
    return values


def hex_to_xy(hex1: float, hex2: float) -> tuple[float, float]:
    return hex1 + 0.5 * hex2, SQRT3_OVER_2 * hex2


def hex_to_angles(
    hex1: int,
    hex2: int,
    side: str,
    center_x: float,
    center_y: float,
) -> tuple[float, float]:
    x, y = hex_to_xy(hex1, hex2)
    local_azimuth = (x - center_x) * INTEROMMATIDIAL_RAD
    elevation = (y - center_y) * INTEROMMATIDIAL_RAD
    side_sign = -1.0 if side == "L" else 1.0
    azimuth = side_sign * (EYE_CENTER_AZIMUTH_RAD + local_azimuth)
    return azimuth, elevation


def load_nodes(nodes_path: Path) -> list[dict[str, Any]]:
    nodes: list[dict[str, Any]] = []
    with nodes_path.open(encoding="utf-8") as stream:
        for line_number, line in enumerate(stream):
            record = json.loads(line)
            record["index"] = line_number
            nodes.append(record)
    return nodes


def load_type_hex(
    annotations_path: Path,
    cell_type: str,
) -> dict[int, tuple[int, int]]:
    import pyarrow.feather as feather

    table = feather.read_table(
        annotations_path,
        columns=["bodyId", "type", "assignedOlHex1", "assignedOlHex2"],
    )
    body_ids = table.column("bodyId").to_pylist()
    types = table.column("type").to_pylist()
    hex1_values = table.column("assignedOlHex1").to_pylist()
    hex2_values = table.column("assignedOlHex2").to_pylist()
    mapping: dict[int, tuple[int, int]] = {}
    for body_id, annotated_type, hex1, hex2 in zip(
            body_ids, types, hex1_values, hex2_values):
        if annotated_type != cell_type or hex1 is None or hex2 is None:
            continue
        mapping[int(body_id)] = (int(hex1), int(hex2))
    if not mapping:
        raise RuntimeError(
            f"no {cell_type} assignedOlHex coordinates in annotations")
    return mapping


def strongest_typed_target(
    source: int,
    indptr: array.array,
    indices: array.array,
    weights: array.array,
    nodes: list[dict[str, Any]],
    hex_by_body: dict[int, tuple[int, int]],
    index_by_body: dict[int, int],
) -> tuple[float, int, int, int, int] | None:
    start = indptr[source]
    end = indptr[source + 1]
    best: tuple[float, int, int, int, int] | None = None
    for edge in range(start, end):
        target = indices[edge]
        target_body = int(nodes[target]["id"])
        if target_body not in hex_by_body:
            continue
        hex1, hex2 = hex_by_body[target_body]
        weight = float(weights[edge])
        target_index = index_by_body.get(target_body, target)
        candidate = (weight, -target_index, target_index, target_body, hex1, hex2)
        if best is None or candidate[0] > best[0] or (
                candidate[0] == best[0] and candidate[1] > best[1]):
            best = (weight, -target_index, target_index, target_body, hex1, hex2)
    if best is None:
        return None
    weight, _, target_index, target_body, hex1, hex2 = best
    return weight, target_index, target_body, hex1, hex2


def build_lattice(
    runtime_dir: Path,
    annotations_path: Path,
) -> dict[str, Any]:
    nodes_path = runtime_dir / "nodes.jsonl"
    indptr_path = runtime_dir / "csr.indptr.i64le"
    indices_path = runtime_dir / "csr.indices.i64le"
    weights_path = runtime_dir / "csr.weights.f64le"
    nodes = load_nodes(nodes_path)
    l1_hex = load_type_hex(annotations_path, "L1")
    l2_hex = load_type_hex(annotations_path, "L2")
    indptr = read_i64le(indptr_path)
    indices = read_i64le(indices_path)
    weights = read_f64le(weights_path)
    node_count = len(nodes)
    if len(indptr) != node_count + 1:
        raise RuntimeError("CSR indptr length does not match nodes.jsonl")

    l1_index_by_body = {
        int(node["id"]): node["index"]
        for node in nodes
        if node.get("type") == "L1"
    }
    l2_index_by_body = {
        int(node["id"]): node["index"]
        for node in nodes
        if node.get("type") == "L2"
    }
    hex_points: list[tuple[float, float]] = []
    seen_hex: set[tuple[int, int]] = set()
    for hex1, hex2 in l1_hex.values():
        key = (hex1, hex2)
        if key in seen_hex:
            continue
        seen_hex.add(key)
        hex_points.append(hex_to_xy(hex1, hex2))
    center_x = sum(point[0] for point in hex_points) / len(hex_points)
    center_y = sum(point[1] for point in hex_points) / len(hex_points)

    photoreceptors: list[dict[str, Any]] = []
    missing_l1 = 0
    mapped_l2 = 0
    r_total = 0
    for node in nodes:
        if node.get("type") != "R1-R6":
            continue
        r_total += 1
        source = node["index"]
        l1_target = strongest_typed_target(
            source, indptr, indices, weights, nodes, l1_hex, l1_index_by_body)
        if l1_target is None:
            missing_l1 += 1
            continue
        l1_weight, l1_index, l1_body_id, hex1, hex2 = l1_target
        side = node.get("side") or "U"
        azimuth, elevation = hex_to_angles(
            hex1, hex2, side, center_x, center_y)
        row = {
            "index": source,
            "body_id": int(node["id"]),
            "side": side,
            "hex1": hex1,
            "hex2": hex2,
            "l1_index": l1_index,
            "l1_body_id": l1_body_id,
            "l1_weight": l1_weight,
            "azimuth": azimuth,
            "elevation": elevation,
        }
        l2_target = strongest_typed_target(
            source, indptr, indices, weights, nodes, l2_hex, l2_index_by_body)
        if l2_target is not None:
            l2_weight, l2_index, l2_body_id, _, _ = l2_target
            row["l2_index"] = l2_index
            row["l2_body_id"] = l2_body_id
            row["l2_weight"] = l2_weight
            mapped_l2 += 1
        photoreceptors.append(row)
    photoreceptors.sort(key=lambda item: item["index"])
    return {
        "schema": SCHEMA,
        "photoreceptors": photoreceptors,
        "provenance": {
            "r1_r6_total": r_total,
            "mapped_count": len(photoreceptors),
            "mapped_l2_count": mapped_l2,
            "unmapped_count": missing_l1,
            "hex_center_x": center_x,
            "hex_center_y": center_y,
            "interommatidial_rad": INTEROMMATIDIAL_RAD,
            "eye_center_azimuth_rad": EYE_CENTER_AZIMUTH_RAD,
            "angle_mapping":
                "engineering: axial hex → 5° scale, mirrored by side around ±90°",
            "hex_source":
                "L1 assignedOlHex1/2 inherited via max R→L1 CSR weight; "
                "L2 mapped via max R→L2 CSR weight",
            "nodes_sha256": sha256_file(nodes_path),
            "csr_indptr_sha256": sha256_file(indptr_path),
            "csr_indices_sha256": sha256_file(indices_path),
            "csr_weights_sha256": sha256_file(weights_path),
            "annotations_sha256": sha256_file(annotations_path),
        },
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--runtime-dir", default="data/generated/full")
    parser.add_argument(
        "--annotations",
        default="data/raw/body-annotations-male-cns-v1.0-minconf-0.5.feather")
    parser.add_argument(
        "--output",
        default="data/generated/full/photoreceptor-lattice.json")
    args = parser.parse_args()
    runtime_dir = Path(args.runtime_dir)
    annotations_path = Path(args.annotations)
    if not runtime_dir.is_dir():
        raise SystemExit(f"missing runtime directory: {runtime_dir}")
    if not annotations_path.is_file():
        raise SystemExit(f"missing annotations: {annotations_path}")
    document = build_lattice(runtime_dir, annotations_path)
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(
        json.dumps(document, ensure_ascii=False, sort_keys=True, indent=2) + "\n",
        encoding="utf-8")
    provenance = document["provenance"]
    sides: dict[str, int] = {}
    for cell in document["photoreceptors"]:
        sides[cell["side"]] = sides.get(cell["side"], 0) + 1
    locked = [
        cell for cell in document["photoreceptors"]
        if cell["index"] == 5864
    ]
    locked_note = "absent"
    if locked:
        cell = locked[0]
        locked_note = (
            f"index=5864 -> L1 {cell['l1_index']} "
            f"hex=({cell['hex1']},{cell['hex2']}) weight={cell['l1_weight']}"
        )
        if "l2_index" in cell:
            locked_note += (
                f" L2 {cell['l2_index']} weight={cell['l2_weight']}"
            )
    print(
        f"M18 lattice: mapped={provenance['mapped_count']}/"
        f"{provenance['r1_r6_total']} unmapped={provenance['unmapped_count']} "
        f"l2={provenance.get('mapped_l2_count', 0)} "
        f"sides={sides} locked={locked_note} output={output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
