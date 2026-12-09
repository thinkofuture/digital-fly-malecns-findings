# M102 R-side disinhibition cut (DF-896)

M101 named the gatekeepers: tonic AMMC026 inhibition buries JO_R
(47 vs 446) and DNge142/DNg98/AN ascending buries SNch10_R (25 vs
198). A gate is a prediction: lift it and the cell fires. M102 lifts
it — every inhibitory edge onto JO_R + SNch10_R cleared in one
probe-only cut (M45 pattern, sources keep all other outgoing) — and
watches JO_R, SNch10_R, DNp73 and the DN1a turn on wall runs.

## Design

Three closed-loop runs x 1024 steps, 8x128 windows, base leg plant,
proprio on, motion off (D1), lateralized touch on: `wall_intact` +
`wall_cut` (M87 start) + `free_intact` (control). Contact attribution
reuses the M87 wall_fraction ≥ 0.5 margin.

Schema `digital-fly.m102.activity.v1` ->
`docs/fixtures/m102/activity-report.json`.

| Field | Rule |
|-------|------|
| `cut_unlocks_jo_r` | cut contact spikes > intact AND > 0 |
| `cut_unlocks_snch10_r` | same for SNch10_R |
| `dnp73_answers` | DNp73 contact spikes cut > intact |
| `dn1a_gap_moves` | contact DN1a-turn moves (>= max(4, half)) |
| `tracks_world_flow` | always false |
| `human_stop_live_disinhibition` | always true |

Probe **PASSES** when all three runs completed. Unlocks without
answers means the cells fire but the wave dies before DNp73 (next
hop missing). No unlocks means the silence is not (only) this
inhibition — intrinsic conductances, graded upstream, or the drive
itself. Either way, not gain knobs, never live by default.

## Measured 2026-09-19

`scripts/m102-check.sh` PASS. Cut 30 sources / 30 edges (all
inhibitory edges onto JO_R + SNch10_R, verified zero remaining).
**Everything unlocks**: JO_R contact 0 → 11, SNch10_R 0 → 10,
DNp73 contact 1 → 5 (`answers=true`), DN1a contact-turn moves
(`gap_moves=true`, turn −68 → −10). Inhibition was the whole story —
the touch→JO→DNp73→turn chain is complete and causal in probe, end to
end. `unstick=false`: the turn moves but the animal still pins (no leg
coupling for the freed signal yet — the M97/M103 wiring question).
Live disinhibition stays STOP (30 sources, tonic firing — cutting live
would rewire baseline, not just contact; needs human decision +
snapshot bump).

No looming. No NT flip. No M6/M7. No live anatomy cut or leg wiring. No
M10 expand. No force/torque/motion_scale hike. Live tau=0,
highpass=false, l1_on=false, touch common-mode, proprio+signs on.
Snapshot m86 untouched.

## CLI

```bash
./DigitalFly --m102-self-check
./DigitalFly --m102-activity-probe --runtime-dir data/generated/full \
  --m102-report docs/fixtures/m102/activity-report.json
```

See also [M101 gatekeepers](m101-proprio-gatekeepers.md) (the names),
[M45 Tm2 inh cut](m45-tm2-inh-cut.md) (cut pattern),
[M100 proprio readout](m100-proprio-readout.md) (the verdict).
