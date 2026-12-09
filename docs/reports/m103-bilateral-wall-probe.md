# M103 bilateral wall probe

Probe-only falsification of the existing live M103 DNp73 leg connection. It uses
the M87/M83B contact definition, M103 shipped live defaults and the actual
`M8Organism.step()` path. The only paired intervention is the existing
`dnp73_leg_enabled` flag. M10 and DN1a, sensory configuration, world geometry,
steps and each seed/pose pair are otherwise identical.

Each of the four rectangular walls is approached from three fixed tangent
offsets (`-0.25`, `0`, `+0.25`) with paired seeds `801`, `802`, `803`; 24 runs
of 1024 neural steps are reported. Wall contact excludes ground-only contact
using `M87Runner.is_wall_touch`. Unstick requires at least 128 consecutive
non-wall-contact steps after wall contact and increased distance from that wall.
When both arms meet that gate, an ON distance advantage of at least one body
diameter (0.06 world units) counts as significant. Completed runs alone have
no behavioral pass status.

Run with `scripts/m103-wall-probe.sh`. The probe writes
`docs/fixtures/m103/bilateral-wall-probe.json`, including each run's contact
steps/ratio, path, yaw, left/right JO and SNch10 input-current sums and spike
counts, DNp73 and DN1a spike pairs, final away-normal velocity, wall distance
and separate simulated/wall-clock durations. The result is
`DNp73_CAUSAL_UNSTICK` only when an ON arm clears the hard gate and its paired
OFF arm fails it or is significantly worse; otherwise it records
`NO_CAUSAL_UNSTICK` and preserves all measurements.

## Measured result (2026-09-26)

The probe completed all 24 runs and reported `NO_CAUSAL_UNSTICK`: 0/12 DNp73-on
runs and 0/12 DNp73-off runs passed the hard unstick gate. First contact
occurred at steps 123–199; contact ratio was 0.7627–0.8486. Final wall distance
was −0.02254 to −0.00973 world units, away-normal velocity −0.0380 to +0.0420,
path length 0.04823–0.06716, and net yaw −0.05105 to +0.00177. Each run simulated
1.024 s and took 4.88–5.21 s wall-clock. The complete per-run measurements are
in `docs/fixtures/m103/bilateral-wall-probe.json`.

JO and SNch10 left/right input-current differences were nonzero in 24/24 runs,
but all four cell spike totals (JO_L, JO_R, SNch10_L, SNch10_R) were 0 in all
24 runs. DNp73 still fired (aggregate L/R totals 204/112; on 103/59, off
101/53); its L-R spike difference was nonzero in 23/24 runs and ranged from
−1 to +15. DN1a L-R spike difference ranged from −231 to +26. The earliest
clear attenuation in the recorded chain is therefore sensory current → JO /
SNch10 cell spikes, not sensory current → DNp73 spikes.

This agrees with the M102 result: its probe-only unilateral R-side inhibitory
cut unlocked JO_R (0 → 11) and SNch10_R (0 → 10) firing, but still did not
unstick (`unstick=false`). This M103 run records the four cells directly under
shipped live defaults; it does not repeat the cut or change live physiology.
The agreement does not by itself prove inhibition is the cause.

## Human decision gate

Do not change live physiology or start M105 on the basis of this result. The
next step requires human approval to either stop and accept the pinned
phenotype, or open a separate mechanism probe. No live changes are authorized
by this report.

## Disinhibition interaction probe

The independent mechanism probe combines the already validated M102
probe-only R-side inhibitory-edge cut with the M103 `dnp73_leg_enabled` flag:
east and west mirror walls × three matched poses/seeds × intact/cut graph ×
DNp73 on/off (24 runs, 1024 steps each). The graph cut removes only inhibitory
edges targeting JO_R and SNch10_R; the report verifies zero such edges remain
and that all other outgoing edges are preserved. All six neuron spike counts,
contact metrics, distance, velocity, path, yaw and simulated/wall-clock times
are recorded per arm. This is separate from the shipped-live v2 fixture and
does not change its meaning, defaults, or snapshot schema.

The hard combined gate requires cut+on to pass 128 consecutive wall-free steps
with increased wall distance. For each matched control (cut+off and intact+on),
either the control must fail the unstick gate or cut+on must finish at least
0.06 world units farther from the wall. Both comparisons must pass. Otherwise the report must say
`NO_COMBINED_CAUSAL_UNSTICK`; completed runs are not a behavioral pass.

M102 already showed that its unilateral R-side cut releases JO_R and SNch10_R
spiking but does not unstick. This interaction probe reuses that exact graph
override construction and adds the DNp73 on/off factor; it does not repeat any
intervention in live configuration. See
`docs/fixtures/m103/disinhibition-interaction.json` for measured arm results.

The 2026-09-26 east/west matrix completed 24/24 runs and returned
`NO_COMBINED_CAUSAL_UNSTICK`: 0/24 runs passed the unstick gate, including
0/6 cut+on runs. The cut removed exactly 30 inhibitory edges from 30 sources;
zero inhibitory edges to JO_R/SNch10_R remained and all other 25,582,908
outgoing graph edges were retained (25,582,938 before the cut). The cut
unlocked R-side cells in this matrix: JO_R rose from 0 intact spikes to 548
cut spikes, and SNch10_R from 0 to 502. Left cell totals remained zero.
Across the 24 arms, first contact was at steps 117–185; contact ratio was
0.7959–0.8721, final wall distance −0.02265 to −0.00945, away-normal velocity
−0.03799 to +0.04196, path 0.04823–0.06716, and net yaw −0.04861 to +0.00177.
Each run simulated 1.024 s and took 4.91–5.17 s wall-clock. Aggregate DNp73
spikes were L/R 210/106 and DN1a spikes 2,883/5,545. Full per-run values,
including contact-end steps where contact ended, are in the fixture.

Thus the M102 cut does unlock the recorded R cells in this two-wall matrix,
but pairing it with DNp73 actuation still does not unstick. This is consistent
with M102's finding that R-side disinhibition alone is insufficient; it does
not establish why the combination fails. No tonic inhibition, gains,
anatomy, shipped defaults, or snapshot schema were changed. Do not start M105
or modify live configuration; the next step remains a human decision to stop
and accept the pinned phenotype, or authorize a separately scoped probe.

## Downstream transfer audit (2026-09-26)

This audit reuses the interaction probe's same east/west walls, three poses and
seeds, intact/cut graph override, and DNp73 on/off arms: 24 runs × 1024 steps.
The R-side cut is the existing M102 probe-only override; it removes inhibitory
edges only into JO_R and SNch10_R. The cut→JO_R and JO_R→DNp73_R comparisons use
the matched DNp73-off arms to avoid leg/body feedback. The audit completed all
24 runs with valid pre-first-contact, early-contact, and late-contact samples.
It simulated 24.576 s and took 242.523 s wall-clock. The independent fixture is
`docs/fixtures/m103/downstream-transfer-audit.json` (schema v2).

JO-EV1_L/R are the existing JO sensory readouts, not a separate intermediate
layer. The report obtains the direct JO→DNp73 graph weights from the runtime
graph (L=68, R=39). Sensory current is sampled before each neural step; spike
and membrane readouts are sampled after it. Membrane is only a cell-state
proxy, not direct synaptic-input telemetry. The unilateral cut changed JO_R
early-contact spikes in the same direction for all three seeds on both walls
(east: +6, +5, +6; west: +6, +6, +7 versus intact DNp73-off). But paired
DNp73_R membrane/spike response did not have a nonzero, direction-consistent
effect across three seeds. This is the earliest unresponsive link:
`JO_R spike event → DNp73_R membrane/state or spike`.

The DNp73-exclusive M86 force/torque component changed consistently in the
cut+on versus cut+off pairs, but the body-tick total actuation did not. Total
actuation is reconstructed by averaging the same M11 + DN1a + DNp73 force and
torque contributions over each configured body-tick interval; it is not a
direct internal world-sample telemetry field. Across cut arms, the summed
early+late DNp73 inward-force component was −259.94 (on) versus 0 (off), while
the corresponding reconstructed total was −2894.29 versus −2724.57; these
totals are descriptive, not a causal aggregate because the seed-paired gate
did not agree in direction. Away-normal motion likewise had no
three-seed-consistent paired effect. The east/west inward-force mirror check
passed for 5 nonzero pairs; zero-force pairs were recorded as absent events,
and no yaw-mirror claim is made because the graph cut is unilateral.

The audit verdict is `DOWNSTREAM_TRANSFER_AUDIT_COMPLETE_NO_LIVE_AUTHORIZATION`:
this means the matrix and staged observations were complete, not that transfer
or behavior passed. It does not authorize live changes or M105. Human decision
gate remains: stop and accept the pinned phenotype, or explicitly authorize a
separately scoped mechanism probe.
