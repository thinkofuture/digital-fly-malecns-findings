# M0 runtime baseline (DF-002)

## Contract

| Item | M0 value | Status |
|---|---:|---|
| Deployment target | macOS 14.0 | Build floor only; not a product minimum claim |
| CPU architecture | arm64 | Required for the recorded baseline |
| Minimum Apple Silicon | 未承诺 | Must be measured before publishing a minimum machine |
| Process memory cap | 1,024 MiB soft budget | Provisional engineering guardrail; occupancy unmeasured |
| Neural update rate | 1,000 Hz (`dt = 1 ms`) | Target contract |
| World/render update rate | 60 Hz | Target contract |
| M0 behavior | Static overlay dot | No neural or motion workload yet |

The 1 kHz and 60 Hz rates are scheduling targets from the project core/TODO, not measured performance claims. No CPU occupancy, GPU occupancy, or end-to-end latency claim is made in M0.

## Live clock contract

In M8 live mode, simulation time advances by exactly one neural `dt` for each completed organism step. The display callback requests work at 60 Hz, but the loop does not catch up missed wall-clock time; full-edge propagation can reduce the wall-clock rate further. Neural delays, time constants, and body dynamics therefore remain defined in simulation time and must not be silently rescaled to match rendering or wall time.

Every P2 behavioral acceptance result must report simulated duration and wall-clock duration separately. The project must not claim real-time or biological-duration behavior until the measured end-to-end live rate reaches an explicitly declared target.

## Recorded benchmark machine

Recorded 2026-09-14 (Asia/Singapore): Mac mini `Mac16,10`, Apple M4, 10 cores (4 performance + 6 efficiency), 16 GB RAM, arm64, macOS 26.3.1 (build 25D771280a), Xcode 26.0.1, Swift 6.2. This is a reproducibility anchor, not a minimum hardware promise.

## Repeatable measurement method

1. Run `scripts/check.sh` to regenerate, build, test, and verify startup.
2. Launch `.build/Build/Products/Debug/DigitalFly.app` for a clean run on the recorded machine.
3. During a fixed 60-second capture, record process RSS with Activity Monitor or `ps -o pid,rss,etime -p <PID>` once per second; record CPU/GPU occupancy with Instruments' **Game Performance** or **Activity Monitor**.
4. Repeat three times after a fresh launch, keeping the same scene, display scale, and capture duration. Report median and maximum RSS, median CPU/GPU occupancy, and missed 1 kHz/60 Hz ticks once those loops exist.

M0's self-check is finite and only proves executable/AppKit/Metal-link startup; it is not a performance sample. M2 build checks compile `Probe.metal` when the Xcode Metal Toolchain is installed (the recorded machine has it installed).

## M2 short benchmark (DF-203)

The M2 benchmark uses the full resident CNS CSR, Float32 Metal LIF, `dt=1 ms`, and synapses disabled. It is a technical throughput measurement only; it does not claim biological or behavioral validity. The reproducible command is `scripts/m2-check.sh` (30 seconds), or the app's `--m2-benchmark --duration-seconds N` entry point. A 3600-second run is deliberately not part of automated acceptance.

Acceptance run on the recorded machine (2026-09-14): full resident graph `166700` nodes / `25582938` edges, load time `11.777s`, `108815` steps in `30.000s`, step time `0.000276s`, real-time `3.627x`, maximum RSS `276.4 MiB`, numeric anomalies `0`. Workload was 166700 LIF updates per step with synapses disabled and no injection (“silent”); it does not claim to traverse all 25,582,938 edges per step. The separate full propagation stress initialized the Metal graph in `5.692s`, then triggered all 166700 source spikes and traversed outgoing CSR in `0.050s`; post-step pending-input validation took `1.566s`. It reported `166330` nonzero pending targets, expected/actual pending-input sum `124177617`, relative error `0`, finite state, and zero numeric anomalies. This is a short run, not a one-hour stability claim; the 1 kHz target is exceeded for the resident LIF workload but is not extrapolated to biological validity.

The full smoke was also measured with `/usr/bin/time -l`: maximum RSS `297,697,280` bytes and peak memory footprint `794,428,616` bytes (~758 MiB), below the provisional 1 GiB soft budget. The stress step uses Metal atomic-float propagation and intentionally does not create a full output readback.

## M2 one-hour stability runs (DF-203)

The first full-CNS one-hour run (2026-09-14) completed with `10,278,973` steps, `2.855x` real-time, RSS `298.8 MiB`, peak physical footprint `2.15 GiB`, and zero numeric anomalies. It exceeded the provisional 1 GiB footprint budget. The run used the same resident, synapses-disabled workload described above.

The formal rerun after adding a per-step `autoreleasepool` around the Metal command-buffer/encoder lifecycle completed with `9,284,029` steps in `3600.000s`, `2.579x` real-time, step time `0.000388s`, RSS `270.7 MiB`, peak physical footprint `737 MiB`, and zero numeric anomalies (app and wrapper exit `0`). Sixty one-minute samples remained at `541 MB` current physical footprint and `737 MB` peak. The exact log is on the external SSD at `/Volumes/SSD2T/DigitalFlyData/benchmarks/m2-one-hour-2026-09-14-113259.log`.

RSS is the resident set reported by `/usr/bin/time -l`; physical footprint includes resources charged to the process, while virtual mappings reserve address space without implying resident memory. The high-confidence root cause of the first-run growth was delayed reclamation of Metal command-buffer/encoder Objective-C objects because `executeStep` lacked a per-step autorelease pool: the first run's excess was about `149.5 bytes/step`, while the fixed run remained stable through `3,396,803` steps (900 seconds) and `9,284,029` steps (one hour). The I/O Accelerator category also remained stable at about `201.3 MiB`, so it was not the continuing growth source. This is an engineering diagnosis based on these measurements, not a claim about every Metal workload.
## Profiling evidence and xctrace record (DF-203)

The administrator supplied a privileged `powermetrics` capture for the full-CNS run. Evidence files are `/Volumes/SSD2T/DigitalFlyData/benchmarks/powermetrics-2026-09-14-161923.txt` and `/Volumes/SSD2T/DigitalFlyData/benchmarks/powermetrics-2026-09-14-161923-app.log`. The original administrator command line was not embedded in the text artifact; the recorded analysis used standard `rg`/`awk` parsing of the named fields, without reconstructing or claiming an unavailable command invocation. The powermetrics header reports OS build `25D2128`, while the app log reports `25D771280a`; both identify the same recorded Mac model, but this build mismatch is retained as a provenance caveat.

The capture contains `60` samples from `16:19:39` through `16:20:39` (+0800), totaling `60.348s` of reported sample elapsed time at approximately 1s intervals. The app log records a `90.000s` full-CNS run with `282,880` steps, step time `0.000318s`, real-time `3.143x`, `rss_max=709.3MiB`, `numeric_anomalies=0`, and `__APP_EXIT_CODE__=0`. CPU active residency is reported here as the unweighted mean of CPU 0–9 per sample (a system-level occupancy proxy, not process-exclusive): min/median/max `6.564% / 13.538% / 27.921%`. GPU HW active residency: `95.210% / 97.785% / 99.430%`. CPU power: `872 / 1129.5 / 3765 mW`; GPU power appears twice per sample, so the processor-summary line (the one used by Combined Power) is `1200 / 5765.5 / 6369 mW`, while the GPU-section line is `1193 / 5770.5 / 6369 mW`. Combined CPU+GPU+ANE power: `2238 / 6791.5 / 9542 mW`. The corresponding trapezoid-free sample sum is an approximate reported-interval energy of `74.580 J` CPU, `242.595 J` GPU, and `317.172 J` combined; it is derived from per-sample power and is not a separately measured energy counter. No explicit SoC-power field is present; Combined Power is not relabeled as SoC power. Thermal pressure was `Nominal` in all `60/60` samples. These are system-level measurements, not process-isolated CPU/GPU or power attribution.

This administrator capture closes the DF-203 occupancy, power/energy-trend, and thermal-trend evidence gap; the one-hour throughput/stability evidence remains the application-level result. The earlier unprivileged xctrace attempts remain recorded separately: Game Performance reached 60s but exited `133` during finalization and TOC export failed with `Document Missing Template Error`; Game Performance Overview exited `1`; Power Profiler exited `134` with an `XRAugmentationManager` assertion. Their artifacts remain under `/Volumes/SSD2T/DigitalFlyData/benchmarks/xctrace-2026-09-14/`, but these tool failures are no longer a DF-203 blocker.
