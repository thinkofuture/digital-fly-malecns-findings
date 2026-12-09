# MaleCNS ETL (M1)

`malecns-manifest.json` is the source-of-truth for three reproducible runtime
inputs plus one separately attributed evidence-only source, all CC-BY-4.0.
Raw files and generated runtime files belong under the
ignored `data/` directory and are never committed.

On this checkout, `data` is an absolute symlink to
`/Volumes/SSD2T/DigitalFlyData`. After mounting the SSD, verify it with
`readlink data` and `test -f data/raw/body-annotations-male-cns-v1.0-minconf-0.5.feather`.
Do not run `fetch.py` or full ETL until the SSD is mounted and that symlink
resolves; otherwise the large dataset could be written to the local disk.

```sh
python3 -m venv .venv
.venv/bin/pip install -r ETL/requirements.txt
.venv/bin/python ETL/fetch.py --manifest ETL/malecns-manifest.json --raw-dir data/raw
.venv/bin/python ETL/etl.py full --manifest ETL/malecns-manifest.json --raw-dir data/raw \
  --output data/generated/full
.venv/bin/python ETL/check_license.py --manifest ETL/malecns-manifest.json \
  --runtime data/generated/full
PYTHON_BIN=.venv/bin/python scripts/m1-check.sh
# strict full mode: missing raw input or pyarrow is an error
PYTHON_BIN=.venv/bin/python scripts/m1-check.sh --strict-full
```

`etl.py fixture` is a four-node fixed fixture used for fast deterministic
tests. Full mode verifies byte size and SHA-256 before parsing the Feather
annotation, neurotransmitter, and complete connectome-weight files. It uses
Arrow record batches and external sorted runs, retains only directed pairs
whose endpoints are in the 166,700 retained nodes, and emits JSONL plus
little-endian CSR binaries. The supplemental max-flow archive remains a
separately attributed circuit-evidence input and is never read into the
runtime graph. The report preserves observed counts; it does not delete the
nine-node difference between the paper's 166,691 headline and the release's
166,700 retained nodes.

The runtime contains low-level observations only. It does not add semantic
variables such as “near target” or “saw danger”.

`ETL/photoreceptor_lattice.py` writes an optional sidecar
`photoreceptor-lattice.json` next to the full runtime. R1-R6 cells inherit
L1 `assignedOlHex` through the strongest R→L1 CSR edge. The CSR binaries
and `nodes.jsonl` are not rewritten.

## M5 six-node demo artifact

`python3 ETL/demo_circuit.py --runtime-dir data/generated/full --raw-dir data/raw`
verifies the
full runtime manifest and its `nodes.jsonl`/`edges.jsonl` checksums before
extracting the fixed six-node path into the small tracked
`ETL/demo-circuit.json`. It matches exact source/target pairs, including the
low weights 1.0, 5.0 and 20.0; no minimum-weight heuristic is used. Repeating
the command is byte-identical and `scripts/m5-check.sh` tests this together
with missing-edge and tampered-runtime failures.

The artifact retains consensus/predicted neurotransmitter metadata and
confidence but leaves sign mapping unset. Positive propagation and a one-step
uniform delay are explicitly switchable engineering approximations only.
Source provenance is the three runtime MaleCNS inputs above; the supplemental
max-flow archive remains evidence-only and is not an artifact/runtime input.
