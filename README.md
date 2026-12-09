# Digital Fly — MaleCNS v1.0 Whole-CNS Connectome Findings (M0–M104)

[中文文档 (README.zh-CN.md)](README.zh-CN.md) · [Detailed Findings & Pitfall Index (FINDINGS.md)](FINDINGS.md)

We ran the complete **MaleCNS v1.0** male *Drosophila* central nervous system connectome (**166,700 neurons / 25,582,938 directed edges**) in a closed sensory–neural–biomechanical loop on Apple Silicon (Metal), across **104 controlled experiments** with strict anti-fake-emergence rules (no behavior state machines, no scripted trajectories, no hand-tuned gain hikes, causal lesions required).

## Key Conclusions (TL;DR — Read This Before You Build)

If you plan to drive an embodied agent directly from a raw whole-CNS connectome + uniform LIF dynamics, these six measured findings will save you weeks:

1. **The source dataset has a half-missing left retina**: MaleCNS v1.0 contains **1,112 left** vs **2,265 right** `R1-R6` photoreceptors (1:2.04), and surviving left ommatidia point dorsally while right ones point equatorially. Without compensation, closed-loop walking turns right **16/16** times ([Eye Forensics](docs/reports/m90-eye-forensics.md)).
2. **A raw uniform-LIF connectome does not compute optic flow (EMD)**: Across 2.5D checker walls, slow optomotor drums, graded lamina release, 5–50 ms `Tm3` delay lines, graded+delay combinations, and 5 ms front-end low-pass filtering, `T4`/`HS` never produced above-noise opponent direction selectivity. Uncalibrated background network avalanche (*aftershock*) swamps external drive (e.g., `HSE` receives 3,105 uncalibrated afferents) ([Low-Pass Gate](docs/reports/m104-frontend-lowpass.md), [Delay Spectrum](docs/reports/m95-delay-spectrum.md)).
3. **Tonic inhibition locks out tactile wall-escape**: During wall contact, mechanosensory `JO-EV1`/`SNch10` stay at **0 spikes** (clamped near −76 mV by tonic inhibition). Cutting all 30 inhibitory edges onto `JO_R`/`SNch10_R` releases spikes (0→11 / 0→10), yet the next hop `JO_R → DNp73_R` still fails to transfer consistently and `DNp73` force (−259) is drowned 10:1 by `DN1a` visual drive (−2,724): **0/24** wall-escape passes ([Bilateral Wall Probe](docs/reports/m103-bilateral-wall-probe.md)).
4. **Effector choice matters more than sensory tuning**: Escape/power muscles (`TTMn`/`DLM`/`DVM`/`b1`) cannot sustain walking. Wiring bilateral leg descending neurons (`DN1a`) immediately yields **20:1** brain-owned closed-loop locomotion, but without saccades (max 3.2°/s vs ~200°/s in real flies), pauses, or reverse gear ([Live Legs](docs/reports/m86-live-legs.md), [MVP Audit](docs/reports/m89-mvp-audit.md)).
5. **Consumer GPU throughput wall**: On Apple M4, resident 166.7k-node LIF without synaptic propagation runs at **2.6×–3.6× real time** (737 MiB peak over 1 hour, 0 anomalies). With full **25.58M-edge** propagation enabled, throughput drops to **~0.2× real time** (~5 s wall-clock per 1.024 s simulated) ([Runtime Baseline](docs/reports/runtime-baseline.md)).
6. **Bottom line**: **Connectome topology ≠ runnable physiology.** Getting natural embodied behavior requires either systematic biophysical parameter fitting (connectome-constrained optimization) or explicit, toggleable peripheral/motor prosthetics around the connectome decision core.

---

## Pitfall Index (Find What You Need Fast)

| Question / Pitfall | Primary Report | Raw Data Fixture |
|---|---|---|
| Why does my MaleCNS fly always turn right? | [m90-eye-forensics.md](docs/reports/m90-eye-forensics.md) | [m90](docs/fixtures/m90) |
| How fast is full-CNS Metal CSR/LIF on Apple Silicon? | [runtime-baseline.md](docs/reports/runtime-baseline.md) | — |
| Why did raw LIF either stay silent or explode? | [FINDINGS.md §3](FINDINGS.md#3-为什么原始权重直接跑-lif-要么全静默要么全网雪崩) | [parameter-ledger.md](docs/reports/parameter-ledger.md) |
| Why did graded lamina + delay lines + low-pass fail to unlock T4 EMD? | [m104-frontend-lowpass.md](docs/reports/m104-frontend-lowpass.md), [m95-delay-spectrum.md](docs/reports/m95-delay-spectrum.md), [m93-graded-delay-combo.md](docs/reports/m93-graded-delay-combo.md) | [m104](docs/fixtures/m104), [m95](docs/fixtures/m95), [m93](docs/fixtures/m93) |
| Which descending neurons actually drive walking (and how were they mined)? | [m83b-mining.md](docs/reports/m83b-mining.md), [m86-live-legs.md](docs/reports/m86-live-legs.md) | [m86](docs/fixtures/m86) |
| Why does tactile wall avoidance fail even after cutting inhibitory gatekeepers? | [m103-bilateral-wall-probe.md](docs/reports/m103-bilateral-wall-probe.md), [m100–m102](docs/reports/m102-disinhibition-cut.md) | [m103](docs/fixtures/m103), [m100–m102](docs/fixtures/m102) |
| What passed vs failed on the honest MVP behavioral audit? | [m89-mvp-audit.md](docs/reports/m89-mvp-audit.md) | — |

See **[FINDINGS.md](FINDINGS.md)** for the full structured synthesis across all six topics.

---

## What Is Included in This Open-Source Release

This repository intentionally strips out ~90 single-use historical probe runners from our internal archive and keeps only reusable components and curated primary evidence:

- **`ETL/`** — Reproducible MaleCNS v1.0 downloader, SHA-256 manifest verification, CC BY 4.0 license check, Arrow→CSR converter, and `R1-R6` photoreceptor lattice builder (see [ETL/README.md](ETL/README.md)).
- **`Sources/DigitalFlyApp/`** — Clean Apple Silicon Swift + Metal engine (`CPULIFEngine` + `MetalLIFEngine` with split E/I conductance, reversal potentials, weight cap, per-neuron graded release, delay rings, and per-neuron synaptic tau), 2.5D visual ray sampler, `DN1a`/`DNp73` leg differential plant, and macOS overlay.
- **`docs/reports/` & `docs/fixtures/`** — Curated primary reports and machine-readable JSON measurements backing every claim above.

---

## Quick Start (macOS 14+ / Apple Silicon)

Requires Xcode Command Line Tools (with Metal Toolchain) and [`xcodegen`](https://github.com/yonaskolb/XcodeGen):

```sh
# 1. Generate project, build, run XCTest, Metal/CPU parity self-check, and ETL unit tests
./scripts/check.sh
```

No large dataset download is required for `scripts/check.sh`.

To run the full 166,700-neuron / 25.58M-edge runtime (requires ~1.5 GB raw + generated MaleCNS v1.0 data):

```sh
# 2. Fetch and build MaleCNS v1.0 runtime (see ETL/README.md)
python3 -m venv .venv && .venv/bin/pip install -r ETL/requirements.txt
.venv/bin/python ETL/fetch.py --manifest ETL/malecns-manifest.json --raw-dir data/raw
.venv/bin/python ETL/etl.py full --manifest ETL/malecns-manifest.json --raw-dir data/raw --output data/generated/full
.venv/bin/python ETL/photoreceptor_lattice.py --runtime-dir data/generated/full --raw-dir data/raw

# 3. Run full-CNS benchmark or closed-loop DN1a walk demo
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --benchmark --duration-seconds 10 --runtime-dir data/generated/full
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --demo-walk --steps 2048
```

## License & Data Attribution

- Code: MIT License ([LICENSE](LICENSE))
- Connectome data (downloaded separately, not bundled): MaleCNS v1.0, CC BY 4.0 ([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md))
