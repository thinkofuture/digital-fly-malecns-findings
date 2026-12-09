# M104 front-end temporal low-pass (DF-898)

M81 closed speed, M88 closed graded-alone, M91/M92/M95 closed delay
(weak gates, no tuning curve, aftershock verdicts). The M81 execution
plan's untested item was front-end-only temporal filtering: global
tau=5ms failed twice (M27 whole-network, M74 slow drum), but nobody ever
gave the visual front-end alone a time constant. Real photoreceptors
and LMCs are low-pass; our R/L1/L2 see every step equally. M104 adds
the mechanism (per-neuron synaptic tau, probe-only) and sweeps it.

## Engine work (CPU + Metal, parity-verified)

- Per-neuron decay factors in `CPULIFEngine` / `MetalLIFEngine`
  (`synaptic_taus` init param, default = global tau = old path,
  bit-identical when uniform) + `scaleCopyFloatIndexed` kernel used only
  when a custom map is present. Validation rejects negative/NaN and
  wrong counts; tiny CPU/Metal parity chain covers mixed taus.
- `M8Organism` probe-only `synaptic_tau_map` (sparse index→tau like
  `synaptic_delays`). Decay is stateless scaling — no history buffer,
  nothing enters snapshots; nil map is the exact old path. Live stays
  tau=0 (`human_stop_live_physiology`).

## Design

Fourteen conditions x 256 steps, motion off (D1), world sampling on,
stimulus parked: static_tau0/tau5 + slow/med/fast x pos/neg x
tau0/tau5-frontend (R/L1/L2 4837 cells at 5ms, M27 literature value).
Fresh organism each.

Schema `digital-fly.m104.activity.v1` ->
`docs/fixtures/m104/activity-report.json`.

| Field | Rule |
|-------|------|
| `t4_opponent_tau0_by_speed` | strict M67 gate, no-filter baseline |
| `t4_opponent_tau5_by_speed` | strict gate, 5ms front-end |
| `tau_unlocks_opponent` | tau5-only signal (any tau5 AND NOT any tau0) |
| `hs_vm_tau5_by_speed` | mirrored 0.5 mV HSE gate |
| `tracks_world_flow` | always false |
| `human_stop_live_physiology` | always true |

Probe **PASSES** when all fourteen conditions ran. `unlocks=true`
graduates to downstream-silence causality; flat-absent everywhere
closes the low-pass hypothesis and leaves ON/OFF separation as the
last EMD suspect before admitting the motion path needs rethinking.

## Measured 2026-09-19

`scripts/m104-check.sh` PASS. Front-end 4837 cells at 5ms, mechanics
green (parity, sane operating point, motors 126–139 throughout).
tau0 replicates M81 (fast weak-true only); tau5 moves the weak gate to
med (fast goes false) — a speed shift, not an unlock:
`unlocks=false`, HS mirror false everywhere. Same weak-gate class as
M66/M68/M81/M88/M91, now with four engine variants behind it (graded,
delay, graded+delay, low-pass) and none above noise. Front-end-tau-alone
closes. Remaining EMD suspect: ON/OFF separation (M105+) — after that,
the motion path needs rethinking, not more front-end knobs.

No looming. No NT flip. No M6/M7. No live anatomy cut, graded, delay,
or tau write. No M10 expand. No force/torque/motion_scale hike. Live
tau=0, highpass=false, l1_on=false. Snapshot m103 untouched.

## CLI

```bash
./DigitalFly --m104-self-check
./DigitalFly --m104-activity-probe --runtime-dir data/generated/full \
  --m104-report docs/fixtures/m104/activity-report.json
```

See also [M81 delay compare](m81-delay-compare.md) (speed ladder),
[M88 graded lamina](m88-graded-lamina.md) (graded alone),
[M91 delay lines](m91-delay-lines.md) (delay alone).
