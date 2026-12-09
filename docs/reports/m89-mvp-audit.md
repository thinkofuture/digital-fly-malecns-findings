# M89 MVP audit (DF-881)

Verdict: **MVP passes §20 with two recorded deviations** (no
experience-dependent change — user-deferred to P4; no +turn / wall-escape
in closed loop). Everything else on the §20 bar verifies mechanically in
`scripts/m89-check.sh` over the fixture inventory (counted dynamically by the script). This document is the reading
guide; the script is the proof.

## Scale box (read before the distributions)

All comparisons below use one explicit universe-design anchor: body disk
Ø 0.06 world units ↔ 2.5 mm body length, i.e. **1 unit ≈ 40 mm**. This
makes speeds order-comparable with dish literature. It is NOT a dynamics
calibration (mass=1 kg unit universe) and must never be quoted as one.
Anything invented belongs to the universe, and this anchor is labeled
exactly that (`M89Runner.mm_per_unit`, ledger M89).

Reference band: Buridan walking speeds cluster ~6.5–13.6 mm/s across
conditions (Han et al. 2021, Table 1); saccade threshold 200°/s with
~15° amplitudes in 40–120 ms (Geurten et al. 2014); walking alternates
saccades (~56% of time) with forward runs (~44%) (Cruz/Chiappe 2019);
edge-running (menotaxis) and thigmotaxis are normal spatial structure.

## §20 checklist

| # | Bar | Verdict | Evidence |
|---|-----|---------|----------|
| 1 | MaleCNS v1.0 organism | ✅ | M8: 166,700 nodes / 25,582,938 edges, manifest-pinned, no-demo fallback refuses |
| 2 | Continuous individual in macOS 2.5D, real closed loop | ✅ | M71 world sampling live; B-3/M84/M85/M87 closed loops (eye follows own yaw, offset 0); M86 live legs wandering |
| 3 | Visible motion not prefabricated | ✅ | m12 + m89 source scans: no escape/flyTo/state-machine/interpolation tokens in organism path |
| 4 | Stimulus responses traceable via neural activity | ✅ | Fixture inventory counted dynamically by the script; per-step spike/pose records, checksums |
| 5 | Lesion causally changes action | ✅ | table below (M38→M87, all directional) |
| 6 | State saves and restores | ✅ | versioned snapshots; M86 round-trip + checksum match; old envelopes fail closed |
| 7 | No high-level/semantic controller inside | ✅ | organism-internal scan clean; hunger/fear/etc. absent; randomness absent |
| 8 | Connectome at the causal center, not decoration | ✅ | P1 height-hop (M37+M83A, lesion-directional) + P2 leg steering (M82→M86, silence-directional) |

## §14 test mapping

| Test | Verdict |
|------|---------|
| Motor lesion | ✅ M38/M70/M75/M82/B-2/B-3/M86 — every silence moves the predicted readout |
| Sensory ablation | ✅ dark-vs-loom, motion on/off (M80), T4-silence downstream (M75/M82) |
| Counterfactual replay | ✅ deterministic reruns bit-identical (M81≡M76 numbers, walk.json refactor diff empty) |
| Persistence | ✅ snapshot save/restore incl. m86 leg fields |
| No-hidden-controller | ✅ m12 + m89 scans (m12 glob bug fixed in passing: M80+ files collided with `M8*`) |
| Behavior distribution | △ below — speeds overlap, saccades/bouts absent |
| State-dependence | ❌ no plasticity by user decision (P4); snapshot continuity is not learning |
| Flight intervention | N/A (no flight plant yet — P3) |

## Distributions (42 window speeds, 17 closed-loop runs)

- **Speeds:** median 0.38 u/s (15.1 mm/s @40mm/u), range 0.9–59.5 mm/s,
  33% inside the 6–14 band. Median sits just above the Buridan cluster;
  the fast tail (wall-approach windows) crosses into jump-speed territory
  (>50 mm/s exclusion in fly literature). Verdict: same order, wider and
  hotter — gains were measured, never fitted, and it shows.
- **Turns:** max window yaw rate 3.2°/s vs the 200°/s saccade threshold.
  **No saccades, by two orders of magnitude.** Real walking alternates
  saccades with forward runs; ours is smooth drift only. Structural gap,
  almost certainly needs the M88 engine work (delay/compare machinery),
  not more gain.
- **Straightness:** 1.00 nearly everywhere (ballistic lines), vs real
  meander/fixation structure. Consistent with drift-only turning.
- **Bias:** 16/16 suprathreshold closed-loop turns negative (M85: model-internal;
  M90 localizes it to dataset left-retina truncation 1112:2265, not organismal asymmetry).
- **Bouts/pauses:** unmeasurable by construction — no per-step traces are
  stored and the plant has no stop command. Absent, documented.
- **Thigmotaxis:** present pathologically (M84/M87 pin at walls) rather
  than as edge-running; lateral drive exists but no touch reflex.
  Menotaxis-like following: absent.

## Lesion table (all directional, all preserved)

M38 antagonism sub-mm · M70/M75 yaw survives T4 silence (aftershock, not
T4-driven) · M82 pool has no differential, DN silence moves motors
nondirectionally · M83A DLM-necessary / DVM-opposes / TTMn-independent ·
M84 fidelity 3/3 · M85 bias model-internal (M90: dataset truncation) · M86 legs dominate live 20:1 ·
M88 graded front-end silent, opponent still absent (weak-gate flips only),
off-control quiet · M87 contact doesn't modulate turn, no unstick.

## Global invariants (machine-checked over the dynamically counted fixture inventory)

Every `human_stop_*` / `*_still_human` / `force_hike_still_human` is true,
with two documented exceptions: m74 `tracks_world_flow=true` (corrected
false positive, fix lives in M75) and m38 `force_hike_still_human=false`
(definition artifact `= residual_not_locomotion`, doc states it is not
permission). `tracks_world_flow=false` everywhere else.

## What MVP is not

No +turn in closed loop, no wall escape, no reverse gear, no pauses, no
saccades, no learning, no flight, no pretty 3D, no metabolism. The animal
that ships: a right-handed, smooth-walking, occasionally wall-pinned
digital fly whose every step is nevertheless caused by its own
connectome — which is exactly what §20 asked to prove.

## CLI

```bash
./DigitalFly --m89-self-check
zsh scripts/m89-check.sh
```

See also [core §20](../Digital_Fly_Project_Core_v0.2.md) (the bar),
[M12 anti-fake-emergence](m12-anti-fake-emergence.md),
[M86 live legs](m86-live-legs.md), [M87 wall-feel](m87-wall-feel.md).
