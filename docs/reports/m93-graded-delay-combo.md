# M93 graded+delay combination (DF-887)

M88 proved graded drive alone shrinks direction gaps instead of growing
opponent ones. M91 proved delay alone gives only a weak Tm3-only opponent.
M92 proved that weak opponent survives Tm3 silence (aftershock, not
Tm3-driven). The last honest combination is both together: graded lamina
release through delayed Tm3 taps on the same slow drum.

## Design

Eleven conditions x 256 steps, motion off (D1), world sampling on,
stimulus parked, live tau=0: `static_graded` + slow pos/neg graded-only +
2 delays (Tm3 10/30 ms) x pos/neg x spiking/graded front-end. Graded set
is the M88 R/L1/L2 lattice set (4837 cells, gain 1.0); delays are the M91
tap/ring; both plumbed probe-only through `M8Organism`
(graded_indices + synaptic_delays together, CSR untouched).

Schema `digital-fly.m93.activity.v1` ->
`docs/fixtures/m93/activity-report.json`.

| Field | Rule |
|-------|------|
| `front_end_silent` | hard PASS — zero spikes in every graded cell/condition |
| `t4_opponent_spiking_by_delay` | strict M67 gate, delay + spiking (M92-intact replicate) |
| `t4_opponent_graded_delay_by_delay` | strict gate, delay + graded (the combination) |
| `t4_opponent_graded_only` | strict gate, slow graded pos vs neg (M88-slow replicate) |
| `combination_beats_alone_by_delay` | combo AND NOT spiking AND NOT graded-only, per delay |
| `hs_vm_*` | mirrored 0.5 mV HSE gate, same three-way split |
| `tracks_world_flow` | always false |
| `human_stop_live_physiology` | always true |

Probe **PASSES** when all eleven conditions ran with a silent front-end.
`beats_alone` true graduates to downstream-silence causality; all-false
converges the EMD gap onto ON/OFF separation or a temporal low-pass —
both engine work, neither a live write.

## Measured 2026-09-19

`scripts/m93-check.sh` PASS. Graded cells=4837, front_end_silent=true,
static_graded motors=137. Graded-only slow 363/347 weak-true (replicates
the M88 slow weak gate). Spiking+delay both true (M92-intact replicate).
Combination d10 true / d30 false — **beats_alone=false**: the combination
creates no new opponent, and graded drive erases the weak d30 opponent
exactly as M88 graded shrank spiking gaps. HS mirror false everywhere.
Per the honesty contract the EMD gap now converges onto ON/OFF
separation or a temporal low-pass, not more gain or live writes.

No looming. No NT flip. No M6/M7. No live anatomy cut, graded, delay, or
tau write. No M10 expand. No force/torque/motion_scale hike. Live tau=0,
highpass=false, l1_on=false. Snapshot m86 untouched.

## CLI

```bash
./DigitalFly --m93-self-check
./DigitalFly --m93-activity-probe --runtime-dir data/generated/full \
  --m93-report docs/fixtures/m93/activity-report.json
```

See also [M88 graded lamina](m88-graded-lamina.md) (graded alone),
[M91 delay lines](m91-delay-lines.md) (delay alone),
[M92 Tm3 silence](m92-tm3-silence.md) (delay causality),
[M80 execution plan](m80-execution-plan.md).
