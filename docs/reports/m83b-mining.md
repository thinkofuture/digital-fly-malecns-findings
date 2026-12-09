# M83B phase-1 DN mining (DF-876B)

M82's pool (7 same-sign + 1) cannot steer differentially. Before building
any leg plant, M83B phase 1 re-measures **all** DNs on slow + fast drums
and mines same-stem L/R opponent pairs (M79 rule). No wiring, no mapping,
no body change. `human_stop_wire_legs=true` always.

## Configuration

| Field | Live default | Scope |
|-------|-------------|-------|
| `motion_enabled` | `false` (D1) | live |
| `world_sampling_enabled` | `true` | live |
| `synaptic_tau` | `0` | live |
| snapshot | `digital-fly.m80.*` | live |

Four conditions (fresh organism, 256 steps): `slow_pos/slow_neg`
(±0.0005 rad/step, M74) + `fast_pos/fast_neg` (±0.005, M81). All 1358
DN indices read out each step (`matches_dn` scan reuse). Only DNs with
\|slow gap\|≥5 or \|fast gap\|≥5 are stored (536 of 1358).

Schema `digital-fly.m83b.activity.v1` →
`docs/fixtures/m83b/dn-gaps.json` (includes `instance` so the opponent
recompute is exact, not type-only).

| Field | Rule |
|-------|------|
| `opponent_pairs` | same stem + explicit L/R + opposite gaps ≥5, per speed |
| `opponent_pair_found` | ≥1 pair (info — zero still PASSes, then STOP, no forcing) |
| `tracks_world_flow` | always false |

## Measured 2026-09-18

1358 DNs, 1170 active, 536 mined, **31 opponent pairs** (16 slow, 15 fast).
Strength is modest everywhere (best min\|gap\|: DN1a slow 12, DNp07 fast 7);
the strong signals (DNp66 +35, DNpe031 fast +49) remain same-sign pools.

Notable: opponent structure is **speed-dependent** — DN1a R4287 is
neg-preferring at slow (−20, replicating M79 exactly) but pos-leaning at
fast (+11); DNp07/DNge103/DNpe041/DN1pB are opponent only at fast.
M82's top-8 replicate across all three runs (1198 +35, 104 +28, 603 −25).

Shortlist for the B-2 leg mapping (human wire decision still required):
**DN1a pair (L2779/R4287) on slow** — strongest slow opponent, R side
triply replicated (M79/M82-selected/M83B). Caveat: slow-specific.

No looming. No NT flip. No M6/M7. No live anatomy cut. No M10 expand or
new readout yet. No force/torque/motion_scale hike. Live tau=0.

## CLI

```bash
./DigitalFly --m83b-self-check
./DigitalFly --m83b-activity-probe --runtime-dir data/generated/full \
  --m83b-report docs/fixtures/m83b/dn-gaps.json
```

See also [M79 DN flow audit](m79-dn-flow-audit.md) (pool + rule),
[M82 DN steering](m82-dn-steering.md) (why the pool can't steer),
[M81 delay compare](m81-delay-compare.md) (fast speed),
[M80 execution plan](m80-execution-plan.md) §5.4 (M83B decisions).
