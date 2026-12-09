# M83B phase-3 closed-loop walking (DF-876B)

B-2 proved the DN1a pair flips sign on imposed flow. Phase 3 closes the
loop: per-step DN1a spikes drive M11 plane/yaw through the recorded gains
with anisotropic leg damping, and the eye follows the body's **own** yaw
(`visual_yaw_offset=0` throughout — reafferent by construction, nothing
imposed). The M10 flight plant is parked read-only. Live is untouched;
`human_stop_live_legs=true` always.

Plain words: this is the first time the animal moves because its own
descending wires fire, sees the world slide because it moved, and that
new view changes what the wires do next. No imposed rotation, no target,
no random drive.

## Plant (probe-only, all new numbers in the ledger)

- Turn torque = (L−R spikes this step) × 0.5; drive force = (L+R) × 10
  along the current heading (B-2 borrowed units).
- Anisotropic damping as a call-level `leg_planar_damping` argument on
  `M11Body.integrate` (forward 2.0 / lateral 8.0): forward glides,
  sideways sticks. `nil` keeps the exact old isotropic branch, so live
  behavior is bit-preserved; the argument never enters snapshots or
  checksums.
- Multi-rate contract mirrored from `M8Organism`: forces accumulate over
  2 neural steps, then one body tick integrates the mean.
- No reverse gear: drive is L+R ≥ 0 by construction. Documented limit,
  not a hidden choice — backward walking needs moonwalker-class wiring
  (future).

## Runs (fresh organism each, 512 steps, grounded height 0)

| Run | Start | Graph |
|-----|-------|-------|
| `free_a` | yaw 0 | intact |
| `free_b` | yaw 0.3 (different initial view) | intact |
| `lesion_a` | yaw 0 | left-leg (2779) outgoing cleared |

Per run: path length, net displacement/yaw, mean speed/yaw-rate,
DN1a totals, M10 totals (read-only), early/late 256-step windows.

Schema `digital-fly.m83b.walk.v1` →
`docs/fixtures/m83b/walk.json`.

| Field | Rule |
|-------|------|
| `walks` | path > 1 mm (M37 residual scale) |
| `turn_follows_proxy_a/b` | net_yaw × turn_proxy > 0 AND \|net_yaw\| > 5e-4 |
| `lesion_matters` | \|intact − lesion net yaw\| > 5e-4 (direction recorded) |
| `tracks_world_flow` | always false |

## Measured 2026-09-18

| Run | Path | Speed | Net yaw | Turn proxy | Follows |
|-----|------|-------|---------|-----------|---------|
| free_a | 0.171 | 0.33 u/s | −0.0039 | −39 | true |
| free_b | 0.291 | 0.57 u/s | −0.0114 | −106 | true |
| lesion_a | 0.140 | 0.27 u/s | −0.0053 | −40 (spikes persist) | lesion test, not fidelity |

Turn/yaw ratio is linear across runs (−39/−0.0039 ≈ −106/−0.0114):
yaw comes out of the integrator from turn torque, not chaos (chaos does
not scale). Silencing L keeps spikes (≈same proxy) but moves yaw
−0.0039 → −0.0053 — the missing +torque is exactly L's causal
contribution. Self-pace (0.33–0.57 u/s) lands in the slow-drum regime
where DN1a steering works: the loop settled where the wheel grips, and
that was measured, not tuned.

Honesty bounds: only − turns observed in closed loop (+ untested here;
B-2 open-loop proved the proxy flips both ways). No wall contact in any
run (pure leg dynamics). Forward-only (no reverse gear, see above).
Millimeter-to-decimeter scale in unit-mass units — direction, not
distance, is the claim.

Acceptance three sentences: (1) turn sign follows proxy sign in both
free runs ✓; (2) left-leg silence moves net yaw the predicted way ✓;
(3) opposite imposed flows give opposite proxies — carried from B-2 ✓.

No looming. No NT flip. No M6/M7. No live anatomy/plant change. No M10
expand or new readout. No force/torque/motion_scale hike. Live tau=0.

## CLI

```bash
./DigitalFly --m83b-self-check
./DigitalFly --m83b-walk-probe --runtime-dir data/generated/full \
  --m83b-walk-report docs/fixtures/m83b/walk.json
```

See also [M83B mining](m83b-mining.md), [M83B leg mapping](m83b-leg-mapping.md),
[M11 reduced body](../Sources/DigitalFlyApp/M11Body.swift) (leg damping branch),
[M80 execution plan](m80-execution-plan.md) §5.4.
