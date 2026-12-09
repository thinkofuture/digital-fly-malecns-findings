# M101 proprio gatekeeper audit (DF-895)

M100 proved the proprio bundle is inhibited at the front door (JO at
−76, SNch10 at −71, zero spikes). Inhibition has authors. M101 names
them: one `incoming_edges` scan per cell split by `runtime.source_signs`
(M44 pattern), per-step readout of the union afferents on wall + free
runs, contact-window exc/inh event counts, top-10 inhibitor ranking per
cell. The ranking is disinhibition candidacy — record only, no lesion.

## Design

Two closed-loop runs x 1024 steps, base leg plant, proprio on, motion
off (D1), lateralized touch on: `wall_run` (M87 start) + `free_run`
(control). Contact attribution reuses the M87 wall_fraction ≥ 0.5
margin. Per cell: `inh_dominates_contact` (inh events > exc, > 0) and
`exc_persists_contact` (exc > 0, drive arrives but loses); both true =
gatekeeper. All four gatekeepers = `inh_explains_silence`.

Schema `digital-fly.m101.activity.v1` ->
`docs/fixtures/m101/activity-report.json`.

| Field | Rule |
|-------|------|
| `gatekeeper_cell_count` | cells with dominate + persist |
| `inh_explains_silence` | 4/4 gatekeepers |
| `top_inhibitors` | top 10 by contact spikes per cell (re-sorted in check) |
| `tracks_world_flow` | always false |
| `human_stop_live_disinhibition` | always true |

Probe **PASSES** when both runs completed. Named gatekeepers graduate
to probe-only disinhibition cuts (M102+, human decision — same STOP
class as the M45 Tm2 cuts, never live by default). No gatekeepers
means the shunt comes from elsewhere (intrinsic conductances, graded
release upstream, or neuromodulation) — still not gain.

## Measured 2026-09-19

`scripts/m101-check.sh` PASS. Anatomy: JO 39/30 incoming (30/23 inh),
SNch10 23/33 (9/7 inh). Verdict **2/4 gatekeepers, both right-side**:
JO_R contact exc/inh 47/446, SNch10_R 25/198 — drive arrives, drowned
~10x/8x. Left cells get **zero excitation the entire run** (0 contact,
0 free): nothing to gate, their exc afferents never fire.
The firewall is **tonic, not contact-evoked**: AMMC026 holds JO down
(81 contact / 369 free per cell), DNge142/DNg98/AN05B hold SNch10
(85/337, 72/299) — all fire harder when free. Contact turns the
volume down ~4x but never opens the gate. Disinhibition candidacy for
M102: top R-side AMMC026 + DNge142/DNg98 (probe-only cuts, M45 pattern,
human-gated). A caught probe bug on the way: DN readout omitted the
leg indices, the animal never moved (path 0.0); fixed, wall reached.
`explains=false` overall — the full silence needs the left-side
missing drive too, not just right-side inhibition.

No looming. No NT flip. No M6/M7. No live anatomy cut or leg wiring. No
M10 expand. No force/torque/motion_scale hike. Live tau=0,
highpass=false, l1_on=false, touch common-mode, proprio on, signs on.
Snapshot m86 untouched.

## CLI

```bash
./DigitalFly --m101-self-check
./DigitalFly --m101-activity-probe --runtime-dir data/generated/full \
  --m101-report docs/fixtures/m101/activity-report.json
```

See also [M100 proprio readout](m100-proprio-readout.md) (the verdict),
[M44 Tm2 inhibition](m44-tm2-inhibition.md) (audit pattern),
[M45 Tm2 inh cut](m45-tm2-inh-cut.md) (disinhibition pattern).
