# M100 proprio-cell readout (DF-894)

M99 proved the proprio bundle moves nothing: on/off bit-identical over
1024 steps. Two suspects remain: the four cells never fire (drive below
threshold — gain verdict), or they fire and something downstream holds
the door shut (gating verdict). M100 reads the cells themselves on a
wall run — no inference, just counts.

## Design

Two closed-loop runs x 1024 steps, base leg plant, proprio on, motion
off (D1), lateralized touch on: `wall_run` (M87 start) + `free_run`
(control). Readout: JO-EV1 L/R, SNch10 L/R, DNp73 L/R, DN1a L/R, M10.
Contact attribution reuses the M87 wall_fraction ≥ 0.5 margin.

Schema `digital-fly.m100.activity.v1` ->
`docs/fixtures/m100/activity-report.json`.

| Field | Rule |
|-------|------|
| `proprio_cells_fire` | any of the 4 fires in contact windows |
| `needs_gain` | NOT fire — drive below threshold |
| `downstream_gated` | fire AND DNp73 contact ≤ 2 |
| `tracks_world_flow` | always false |
| `human_stop_live_proprio` | always true |

Probe **PASSES** when both runs completed. `needs_gain=true` sends the
sensory model back for drive scale with ledger entries (no silent hike).
`downstream_gated=true` sends the anatomy back for the inhibitory path
(M44-style audit on DNp73 afferents). Either way, not gain knobs.

## Measured 2026-09-19

`scripts/m100-check.sh` PASS. All four proprio cells: **zero spikes in
1024 steps** — but the Vm reading overturns the naive gain verdict:
JO −76.5/−74.5, SNch10 −71/−70, DNp73 −72.5/−73.1, all pinned at or
below rest (−65), JO near E_inh (−80). The 1000+ contact current
*arrives* and is actively shunted: `gated=true`, `gain=false`. DN1a
meanwhile sits at −61/−63 and fires hundreds of spikes on vision.
So the touch bundle is not under-driven — it is **inhibited at the
front door**. Next: M44-style audit of who holds JO/SNch10 down during
contact (incoming inhibitory afferents' contact spike rates), then the
disinhibition question — all probe-only, all human-gated before live.

No looming. No NT flip. No M6/M7. No live anatomy cut or leg wiring. No
M10 expand. No force/torque/motion_scale hike. Live tau=0,
highpass=false, l1_on=false, touch common-mode, proprio on. Snapshot
m86 untouched.

## CLI

```bash
./DigitalFly --m100-self-check
./DigitalFly --m100-activity-probe --runtime-dir data/generated/full \
  --m100-report docs/fixtures/m100/activity-report.json
```

See also [M99 proprio audit](m99-proprio-wall-audit.md) (the question),
[M94 touch-descending](m94-touch-descending.md) (the thread),
[M44 Tm2 inhibition](m44-tm2-inhibition.md) (gating pattern).
