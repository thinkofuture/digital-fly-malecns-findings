# M88a graded lamina (DF-884)

M81 closed the speed objection; M74/M27 closed global tau. The remaining
suspect for missing EMD was the all-or-none front-end: real fly
photoreceptors and LMCs are non-spiking, but our R/L1/L2 communicate only
in spikes (M78: forcing L1 spikes 300→20000 changed nothing downstream).
M88a makes R/L1/L2 (4837 lattice cells) graded: they integrate normally,
never threshold/reset/spike, and release
`gain × clamp((V−rest)/(threshold−rest), 0, 1)` per edge — spike-equivalent
at threshold, proportional below. Gain 1.0, probe-only (live stays
all-spiking, like `graph_override` precedent, no checksum/snapshot touch).

## Engine work (CPU + Metal, parity-verified)

- Per-neuron graded flag (init param, default off = bit-identical old path)
  in `CPULIFEngine`, `MetalLIFEngine` (`lifIntegrate` skips threshold,
  `propagateSpikes` uses graded release from post-integrate membrane),
  plumbed through `M8Organism` init as probe-only overrides.
- `M88Runner.check()` runs release unit values, a tiny CPU/Metal parity
  chain (graded→spiking, exact spikes + 0.01 membranes over 10 steps),
  and a silence proof (graded cell never spikes under 1e5 injection).

## Configuration

Same M81 drum (static/slow±/med±/fast±, 256 steps, motion off D1, world
sampling on, stimulus parked, tau 0). Seven conditions, fresh organism
each with graded R/L1/L2.

Schema `digital-fly.m88.activity.v1` →
`docs/fixtures/m88/activity-report.json`.

| Field | Rule |
|-------|------|
| `front_end_silent` | hard PASS — zero spikes in the graded set (contract) |
| `t4_opponent_by_speed` | strict M67 gate per speed |
| `graded_unlocks_opponent` | OR over speeds (discovery, never a live write) |
| `hs_vm_follows_by_speed` | mirrored 0.5 mV HSE gate per speed |
| `graded_unlocks_hs_vm` | OR over speeds |
| `tracks_world_flow` | always false |
| `human_stop_live_physiology` | always true |

## Measured 2026-09-18 (revised: legs-off pin)

The first M88 run executed with the live leg plant leaking in (M80-style
`live_like` bypass, found during review) and read all-false. After pinning
`leg_enabled=false`, the clean run reads opponent-true at slow+med —
**on margins of T4c −2 (slow) and T4b −15 (med)**, the same weak-gate
class as the M66/M68 alarms. Not an EMD claim. Two real findings instead:

- Mechanics all green: parity holds, 4837 graded cells fired 0 spikes on
  the full graph, operating point sane (motors 120–153, no flood at
  gain 1.0 — the graded→spike handoff through Mi/Tm works).
- **Graded drive shrinks T4 direction gaps instead of growing opponent
  ones.** Spiking baseline (M81 slow): subtype gaps −42/−73/−77/−62.
  Graded slow: +9/+4/−2/+5. Total slow recruitment 742 vs 1244 spiking,
  and nearly balanced across directions. Continuous graded release drives
  both directions tonically toward saturation; thresholded spikes, for
  all their faults, separated directions better. The weak-gate flips are
  balance noise, not selectivity.
- Legs-on masking, measured in passing: the confounded first run read
  all-false with *larger* gaps (slow 540/681). Self-motion reafference
  from the leg plant reshapes T4 recruitment — one more reason probe
  base configs must pin every live dynamic default (rule now enforced:
  motion/D1, legs/M86).
- HS mirror false everywhere (max gap 1.83 mV, same-direction).
- L1 flood question (M78) inverted and answered: with zero L1 spikes,
  T4 fires in the hundreds. L1 spike count was never the bottleneck.
- Net: graded neither unlocks EMD nor encodes flow in HS. The missing
  piece is isolated, harder than before, to **differential delay** — no
  delay line exists anywhere in the engine (next: parametric source-type
  delay sweep, same honesty contract).

No looming. No NT flip. No M6/M7. No live anatomy cut or graded write.
No M10 expand. No force/torque/motion_scale hike. Live tau=0,
highpass=false, l1_on=false. Snapshot m86 untouched.

## CLI

```bash
./DigitalFly --m88-self-check
./DigitalFly --m88-activity-probe --runtime-dir data/generated/full \
  --m88-report docs/fixtures/m88/activity-report.json
```

See also [M81 delay compare](m81-delay-compare.md) (speed ladder),
[M78 L1 ON](m78-l1-on.md) (the flood it inverts),
[M80 execution plan](m80-execution-plan.md) §5.2.
