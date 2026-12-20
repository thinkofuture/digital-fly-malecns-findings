<div align="center">

# Digital Fly — MaleCNS v1.0 Field Notes

**What actually happens when you plug a 166,700-neuron fruit fly connectome into a closed loop on Apple Silicon.**

[![Platform](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-black?style=flat-square)](#quick-start)
[![Connectome](https://img.shields.io/badge/Data-MaleCNS%20v1.0%20(CC%20BY%204.0)-blue?style=flat-square)](THIRD_PARTY_NOTICES.md)
[![Experiments](https://img.shields.io/badge/Controlled%20Runs-M0%E2%80%93M104-emerald?style=flat-square)](FINDINGS.md)
[![License](https://img.shields.io/badge/Code-MITNC--1.0-red?style=flat-square)](LICENSE)

[简体中文 (README.zh-CN.md)](README.zh-CN.md) · [Detailed Pitfall Index (FINDINGS.md)](FINDINGS.md) · [ETL Guide](ETL/README.md)

</div>

---

> **Sister Repository (FlyWire v783 Open-Loop Audit)**: See also [`thinkofuture/digital-fly-flywire-findings`](https://github.com/thinkofuture/digital-fly-flywire-findings), covering 13 controlled experiments (Exp 1-10b, 3,630 Monte Carlo replays) on the 138,639-neuron FlyWire v783 LIF model (microscopic amplification, single-spike fragility, Bayes-optimal predictability bound, plus upstream hemisphere-inversion issue [`eonsystemspbc/fly-brain#13`](https://github.com/eonsystemspbc/fly-brain/issues/13)).

I built this as a solo experiment (with AI coding & analysis assistance) to test a simple question:

> **If I wire the complete MaleCNS v1.0 fruit fly CNS (`166,700` neurons, `25.58M` directed edges) into a closed sensory–neural–body loop on a Mac — with zero behavior state machines, zero scripted paths, and strict lesion tests — will natural locomotion emerge?**

After **104 controlled milestones (M0–M104)**, I hit a clear scientific boundary. I'm open-sourcing my clean runtime, ETL, and curated measurements here so anyone exploring whole-connectome embodiment doesn't have to hit the same walls.

---

## TL;DR — 6 Things I Learned the Hard Way

| # | Finding | Measured Evidence | Source |
| :-: | :--- | :--- | :---: |
| **1** | **The dataset is half-blind in the left eye** | MaleCNS v1.0 has **1,112 L** vs **2,265 R** `R1-R6` photoreceptors (`1:2.04`), and left ommatidia tilt dorsal. Closed-loop walking turns right **16/16** times. | [M90](docs/reports/m90-eye-forensics.md) |
| **2** | **Raw uniform-LIF cannot compute optic flow** | Graded lamina, `5–50 ms` `Tm3` delays, graded+delay combo, and `5 ms` front-end low-pass all failed to unlock opponent `T4`/`HS` EMD above network noise. | [M95](docs/reports/m95-delay-spectrum.md) · [M104](docs/reports/m104-frontend-lowpass.md) |
| **3** | **Tonic inhibition locks out wall-escape** | Wall contact leaves `JO`/`SNch10` at **0 spikes** (`−76 mV`). Cutting all 30 inhibitory edges frees spikes, yet `JO_R → DNp73_R` still drops out: **0/24** wall escapes. | [M103](docs/reports/m103-bilateral-wall-probe.md) |
| **4** | **Pick leg DNs, not escape muscles** | Escape/power muscles (`TTMn`/`DLM`/`DVM`/`b1`) fail for walking. Wiring `DN1a` immediately gives **20:1** brain-driven locomotion — but smooth drift only (max `3.2°/s`, no saccades). | [M86](docs/reports/m86-live-legs.md) · [M89](docs/reports/m89-mvp-audit.md) |
| **5** | **Consumer GPU throughput wall** | On Apple M4, silent 166.7k LIF runs at **2.6×–3.6× real time** (`737 MiB` over 1 hr). Enabling all **25.58M** edges drops it to **~0.2× real time** (`~5 s` per `1.024 s` sim). | [Baseline](docs/reports/runtime-baseline.md) |
| **6** | **Wiring diagram ≠ runnable brain** | Raw topology proves causal reflexes, not natural behavior. Next step requires biophysical parameter fitting or explicit, toggleable peripheral prosthetics. | [FINDINGS](FINDINGS.md) |

---

## Where the Closed Loop Actually Breaks

```mermaid
flowchart LR
    W["2.5D World"] --> E["Retina R1-R6<br/>⚠️ L:1112 vs R:2265"]
    E --> V["Optic Lobe T4/HS<br/>❌ No EMD above noise"]
    W --> T["Wall Touch JO/SNch10<br/>❌ 0 spikes (-76 mV)"]
    V --> B["Whole MaleCNS (Metal)<br/>⚠️ ~0.2x real time"]
    T -. "cut 30 inh edges" .-> D["DNp73 Transfer<br/>❌ Drowned 10:1 by DN1a"]
    B --> L["DN1a Leg Pair<br/>✅ 20:1 brain-driven walk"]
    L --> P["Reduced Body<br/>⚠️ Right drift, wall-pinned"]
    P --> W
```

---

## Pitfall Index — Jump Straight to What You Need

| If you are wondering... | Read this | Raw JSON |
| :--- | :--- | :--- |
| Why does my MaleCNS fly always turn right? | [m90-eye-forensics.md](docs/reports/m90-eye-forensics.md) | [manifest](ETL/malecns-manifest.json) |
| How fast is 166k-node / 25.58M-edge Metal LIF (and how to fix the 2 GB leak)? | [runtime-baseline.md](docs/reports/runtime-baseline.md) | — |
| Why did raw CSR weights either stay dead silent or explode? | [FINDINGS.md §3](FINDINGS.md#3-原始权重直接跑-lif要么全静默要么全网雪崩) | [ledger](docs/reports/parameter-ledger.md) |
| Why didn't graded release, delay lines, or low-pass unlock T4 EMD? | [m88](docs/reports/m88-graded-lamina.md) · [m93](docs/reports/m93-graded-delay-combo.md) · [m95](docs/reports/m95-delay-spectrum.md) · [m104](docs/reports/m104-frontend-lowpass.md) | [m104](docs/fixtures/m104) |
| How were bilateral leg DNs (`DN1a`) mined and verified? | [m83b-mining.md](docs/reports/m83b-mining.md) · [m86-live-legs.md](docs/reports/m86-live-legs.md) | [m86](docs/fixtures/m86) |
| Where exactly does tactile wall-escape fail hop by hop? | [m100](docs/reports/m100-proprio-readout.md) · [m101](docs/reports/m101-proprio-gatekeepers.md) · [m102](docs/reports/m102-disinhibition-cut.md) · [m103](docs/reports/m103-bilateral-wall-probe.md) | [m103](docs/fixtures/m103) |
| What passed vs failed in the honest behavioral audit? | [m89-mvp-audit.md](docs/reports/m89-mvp-audit.md) | — |

---

## What's Inside This Repo

I stripped out ~90 single-use probe runners from my private archive and kept only the reusable pieces:

- **`ETL/`** — Reproducible MaleCNS v1.0 downloader, SHA-256 verification, CC BY 4.0 license gate, Arrow → CSR builder, and `R1-R6` photoreceptor lattice generator.
- **`Sources/DigitalFlyApp/`** — Clean Swift + Metal engine (`CPULIFEngine` + `MetalLIFEngine` with split E/I conductance, reversal potentials, weight cap, per-neuron graded release, delay rings, and per-neuron tau). Compiles Metal shaders at runtime — **no offline Xcode Metal Toolchain needed**.
- **`docs/reports/` & `docs/fixtures/`** — Curated primary reports and raw JSON outputs backing every number above.

---

## Quick Start

Requires **macOS 14+ (Apple Silicon)**, Xcode Command Line Tools, and [`xcodegen`](https://github.com/yonaskolb/XcodeGen).

```sh
# Zero dataset download needed — generates project, builds, runs XCTest, Metal/CPU parity & ETL tests
./scripts/check.sh
```

<details>
<summary><strong>Run with the full 166,700-neuron / 25.58M-edge MaleCNS v1.0 dataset (~1.5 GB)</strong></summary>

```sh
# 1. Fetch & convert MaleCNS v1.0 (see ETL/README.md)
python3 -m venv .venv && .venv/bin/pip install -r ETL/requirements.txt
.venv/bin/python ETL/fetch.py --manifest ETL/malecns-manifest.json --raw-dir data/raw
.venv/bin/python ETL/etl.py full --manifest ETL/malecns-manifest.json --raw-dir data/raw --output data/generated/full
.venv/bin/python ETL/photoreceptor_lattice.py --runtime-dir data/generated/full --raw-dir data/raw

# 2. Run Metal benchmark or closed-loop DN1a walk
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --benchmark --duration-seconds 10 --runtime-dir data/generated/full
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --demo-walk --steps 2048
```

</details>

---

## Attribution & License

- **Code**: MIT + NO CLAUDE License (MITNC-1.0) ([LICENSE](LICENSE))
- **Connectome Data** *(downloaded separately, not bundled)*: MaleCNS v1.0, CC BY 4.0 ([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md))
- **Note**: Built as an independent personal project with AI coding and analysis assistance.
