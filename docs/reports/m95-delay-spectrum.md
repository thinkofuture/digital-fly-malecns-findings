# M95 Tm3 delay spectrum (DF-889)

M91 tested two taps (10/30 ms) and found a weak Tm3-only opponent; M92
showed it survives Tm3 silence. Before concluding anything about delay,
the honest question is whether 10/30 bracket the real time constant at
all. M95 sweeps five taps — 5/10/20/30/50 ms — on the same slow drum,
spiking front-end, Tm3 outputs only (Mi1 stays a census number).

## Design

Eleven conditions x 256 steps, motion off (D1), world sampling on,
stimulus parked, live tau=0: `static_intact` + 5 taps x pos/neg. Same
tap/ring engine and M67 strict gate as M91; margins ride in the per-arm
T4 totals. Mi1 (1773) is audited but not swept — M91 closed it at 10/30
and nothing here reopens it.

Schema `digital-fly.m95.activity.v1` ->
`docs/fixtures/m95/activity-report.json`.

| Field | Rule |
|-------|------|
| `t4_opponent_by_arm` | strict M67 gate per tap (weak-gate caution applies) |
| `delay_unlocks_opponent` | OR over taps |
| `hs_vm_follows_by_arm` | mirrored 0.5 mV gate per tap |
| `tracks_world_flow` | always false |
| `human_stop_live_physiology` | always true |

Probe **PASSES** when all eleven conditions ran. A tap with a strong,
margined opponent graduates to silence causality (M92 pattern); a flat
spectrum closes the delay-constant hunt and points at ON/OFF separation
or a temporal low-pass.

## Measured 2026-09-19

`scripts/m95-check.sh` PASS. Opponent true only at d10/d30 (the two taps
M91 happened to test), false at d5/d20/d50, HS false everywhere. There
is no tuning curve — worse, d20 sits false between two trues, which a
real delay-tuned EMD should not do. The d10/d30 weak gates read as
balance noise, consistent with M92's aftershock verdict. The
delay-constant hunt closes here; the remaining suspects are ON/OFF
separation or a temporal low-pass (engine work, M96+).

No looming. No NT flip. No M6/M7. No live anatomy cut, graded, delay, or
tau write. No M10 expand. No force/torque/motion_scale hike. Live tau=0,
highpass=false, l1_on=false. Snapshot m86 untouched.

## CLI

```bash
./DigitalFly --m95-self-check
./DigitalFly --m95-activity-probe --runtime-dir data/generated/full \
  --m95-report docs/fixtures/m95/activity-report.json
```

See also [M91 delay lines](m91-delay-lines.md) (two-tap origin),
[M92 Tm3 silence](m92-tm3-silence.md) (causality pattern),
[M81 delay compare](m81-delay-compare.md) (speed ladder).
