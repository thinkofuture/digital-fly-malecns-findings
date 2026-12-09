# M87 wall-feel (DF-880)

M84's long run pinned at a wall with no verdict on whether contact
reaches the steering loop. M87 measures exactly that: per-128-step
windows record wall-contact fraction (wall-normal components only —
ground contact is always on and would fake the metric, a bug caught and
fixed during this milestone), DN1a turn/drive, and yaw.

Wall touch is defined as `|nx|+|ny| > 0.5` on the contact normal:
ground-only contact is exactly (0,0,1) and never counts.

## Design

Two closed-loop runs (base leg plant, 1024 steps):

| Run | Start | Purpose |
|-----|-------|---------|
| `wall_run` | (0, 0.5) facing +y wall | guaranteed wall episode |
| `free_run` | origin, yaw 0 | contact-free baseline |

Schema `digital-fly.m87.activity.v1` →
`docs/fixtures/m87/activity-report.json`.

| Field | Rule |
|-------|------|
| `wall_reached` | any window wall fraction ≥ 0.5 |
| `turns_more/less/same_in_contact` | exactly one true: contact-window \|turn\| vs free ≥2×, ≤½×, else same |
| `unstick_seen` | wall window followed within 2 by a free walking window |
| `yaws_while_pinned` | pinned-window \|yaw\| sum > 5e-4 |
| `tracks_world_flow` | always false |

## Measured 2026-09-18

wall_run reaches the +y wall mid-run (end 0.001/0.986) and pins:
path collapses 0.19 → 0.003 across the contact transition while turn
grows (−2 → −19) and yaw keeps integrating. Verdicts:
**wall_reached=true, same=true** (contact does not modulate turn
magnitude), **unstick=false**, **yaws_while_pinned=true**.
free_run walks 0.49 wall-free throughout.

So contact currents DO flow (proprio on, touch present in the nerve
traffic) but DN1a turning neither rises nor falls for them, and no
unstick occurs. The touch→turn path needed for wall escape does not
exist in current wiring. Rotation is never blocked by walls (yaw torque
has no contact term), so the animal saws yaw back and forth against the
wall instead of leaving — exactly the M84 long-run signature, now with
the mechanism named.

For live-wiring: stuck episodes are a shipped trait. No scripted unstick
ever; the honest fix is mechanosensory→turn wiring (future,
evidence-gated), not a timer.

No looming. No NT flip. No M6/M7. No live anatomy/plant change. No M10
expand or new readout. No force/torque/motion_scale hike. Live tau=0.

## CLI

```bash
./DigitalFly --m87-self-check
./DigitalFly --m87-activity-probe --runtime-dir data/generated/full \
  --m87-report docs/fixtures/m87/activity-report.json
```

See also [M84 robustness](m84-robustness.md) (the stuck long run),
[M83B walking](m83b-walking.md) (plant),
[M80 execution plan](m80-execution-plan.md).
