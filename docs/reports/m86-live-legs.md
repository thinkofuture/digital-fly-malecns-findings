# M86 live leg wiring (DF-879)

M83B proved the DN1a pair steers a probe-only plant; M84 proved it is not
knife-edge; M85 proved the bias is model-internal (M90: most plausibly dataset
left-retina truncation, not organismal asymmetry). M86 wires the pair into the
**live** organism: per-step DN1a spikes add differential plane/yaw force
beside the frozen M10 escape plant. The desktop fly now wanders because
its descending wires fire — the first live behavior owned by the brain
below the neck.

## What changed in live

- New readout: DN1a L2779/R4287 read every step into `M8StepResult.leg_motors`
  (readout is non-consuming; M10 six-cell readout untouched, M8 contract holds).
- New forces: drive = (L+R)×10 along heading, turn = (L−R)×0.5, added to
  the pending M11 sums under the existing `actuatorsEnabled` master switch.
- New damping: `leg_planar_damping` call argument (forward 2.0 / lateral 8.0);
  `nil` keeps the exact old branch. Applied live only when `leg_enabled`;
  `leg_enabled=false` is structurally identical to m80 (zero leg force,
  isotropic damping; readout is proven non-consuming in both engines).
- New config (all checksummed): `leg_enabled=true`, gains, dampings.
- Snapshot bump: `digital-fly.m86.snapshot.v1` /
  `digital-fly.m86.leg-wiring.v1`; old m80 envelopes fail closed.

## What did not change

M10 constants, count (6), mapping, and P1 escape evidence; NT signs;
conversion/cap/tau; motion off (D1); force/torque hikes (still STOP);
no new semantic variables; overlay rendering (follows body pose/yaw).

## Differential-pair audit (replaces one-hot for bilateral legs)

M12's one-hot rule fits single-DOF escape muscles, not a bilateral pair
(one spike moves forward AND yaws). The pair contract instead: common
mode (L+R) drives pure heading force with zero yaw; L/R yaw opposite
with equal magnitude; silence means silence at any yaw. Checked in
`M86Runner.check()` on synthetic spikes.

## Live-defaults wander probe

Two runs through the real `M8Organism.step()` with shipped defaults
(M10 plant active too — that is live reality): `legs_on` vs `legs_off`
(same spikes, no leg actuation — the perfect control). Plus an in-memory
snapshot save/restore round-trip exercising the new checksum path.

Schema `digital-fly.m86.activity.v1` →
`docs/fixtures/m86/activity-report.json`.

| Field | Rule |
|-------|------|
| `walks_live` | on-run path > 1 mm |
| `turn_follows_legs_live` | on-run turn×yaw > 0 AND \|yaw\| > 5e-4 |
| `legs_matter_live` | on vs off differ in path (>1mm) or yaw (>5e-4) |
| `snapshot_roundtrip_ok` | save/restore works, schema/model current |
| `restored_parameter_checksum_match` | checksum survives the round trip |
| `tracks_world_flow` | always false |

## Measured 2026-09-18

legs_on: path 0.338, yaw −0.0047, turn −40 (L61/R101), m10=268.
legs_off: path 0.017, yaw ~0, L95/R101 spikes persist unactuated.
Walks, follows, matters — all true. Legs dominate live motion 20:1 over
M10 aftershock; the escape plant still fires underneath (m10≈260 both).

Shipped traits (documented, not compensated): rightward bias (M85,
dataset-truncation handedness, M90) and wall-stick without touch reflex (M84). A live
fly may circle right and wedge in corners. No gain tweak, no unstick
script — those would be us steering.

No looming. No NT flip. No M6/M7. No live anatomy cut. No M10 expand.
No force/torque/motion_scale hike. Live tau=0, highpass=false, l1_on=false.

## CLI

```bash
./DigitalFly --m86-self-check
./DigitalFly --m86-activity-probe --runtime-dir data/generated/full \
  --m86-report docs/fixtures/m86/activity-report.json
# Observer-only demo (no fixture, no params): live-defaults walk + ASCII map
./DigitalFly --demo-walk [--demo-steps 8192]
```

See also [M83B leg mapping](m83b-leg-mapping.md) (pair),
[M83B walking](m83b-walking.md) (plant),
[M84 robustness](m84-robustness.md) (corners, walls),
[M85 mirror scenery](m85-mirror-scenery.md) (bias source),
[M80 execution plan](m80-execution-plan.md).
