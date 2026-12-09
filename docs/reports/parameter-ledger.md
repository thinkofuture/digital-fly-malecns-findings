# Runtime parameter and source ledger (DF-003)

Every parameter capable of changing neural state, actuation, or visible motion must be added here before it is enabled. M0 has no active behavior loop, so motion-changing defaults are deliberately disabled (`0` or `false`). “Engineering approximation” means a scaffold default, not a biological claim.

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `neural.dt` | s | 0.001 | Engineering approximation | DF-002 1 kHz target | `neural.enabled=false` | 0.0005 / 0.001 / 0.002 s |
| `neural.updateRate` | Hz | 1000 | Engineering approximation | DF-002 target | `neural.enabled=false` | fixed by `dt` sweep |
| `world.renderRate` | Hz | 60 | Engineering approximation | DF-002 target | `render.enabled=false` | 30 / 60 / 120 Hz |
| `lif.restingPotential` | mV | -65 | Hypothesis | Placeholder LIF value; no MaleCNS evidence | `neural.enabled=false` | -70 / -65 / -60 |
| `lif.spikeThreshold` | mV | -50 | Hypothesis | Placeholder LIF value; no MaleCNS evidence | `neural.enabled=false` | -55 / -50 / -45 |
| `lif.resetPotential` | mV | -65 | Hypothesis | Placeholder LIF value; no MaleCNS evidence | `neural.enabled=false` | -70 / -65 / -60 |
| `lif.membraneTimeConstant` | s | 0.020 | Hypothesis | Placeholder LIF value; no MaleCNS evidence | `neural.enabled=false` | 0.010 / 0.020 / 0.040 |
| `lif.refractoryPeriod` | s | 0.002 | Hypothesis | Placeholder LIF value; no MaleCNS evidence | `neural.enabled=false` | 0.001 / 0.002 / 0.004 |
| `synapse.weightScale` | 1 | 1.0 | Engineering approximation | Preserve source edge weights until calibration | `synapse.enabled=false` | 0.5 / 1.0 / 2.0 |
| `synapse.delay` | s | 0 | Hypothesis | Delay is not supplied by the M0 edge dossier | `synapse.enabled=false` | 0 / 0.001 / 0.005 |
| `synapse.sign` | enum | unset | Hypothesis | Neurotransmitter/sign is not present in body annotations; do not infer | `synapse.enabled=false` | pending M1 sign evidence |
| `sensory.gain` | 1 | 0 | Hypothesis | No sensory transducer or calibration exists in M0 | `sensory.enabled=false` | 0 / 0.5 / 1.0 after implementation |
| `sensory.noiseSD` | 1 | 0 | Hypothesis | Noise intentionally absent from scaffold | `sensory.enabled=false` | 0 / 0.01 / 0.05 |
| `actuator.forceGain` | N/spike | 0 | Hypothesis | No muscle/actuator mapping or calibration exists in M0 | `actuator.enabled=false` | 0 / calibrated sweep |
| `actuator.torqueGain` | N·m/spike | 0 | Hypothesis | No muscle/actuator mapping or calibration exists in M0 | `actuator.enabled=false` | 0 / calibrated sweep |

The labels are intentionally conservative: no row is marked “measured” in M0. A future change from `0`/`unset` to an active value must add its calibration run or literature citation and update the sensitivity result.

## M2 neural engine parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `lif.dt` | s | 0.001 | Engineering approximation | Fixed 1 kHz numerical contract | `neural.enabled=false` | 0.0005 / 0.001 / 0.002 |
| `lif.restingPotential` | mV | -65 | Hypothesis | Explicit LIF fixture default; not MaleCNS calibration | `neural.enabled=false` | -70 / -65 / -60 |
| `lif.resetPotential` | mV | -65 | Hypothesis | Explicit LIF fixture default; not MaleCNS calibration | `neural.enabled=false` | -70 / -65 / -60 |
| `lif.threshold` | mV | -50 | Hypothesis | Explicit LIF fixture default; not MaleCNS calibration | `neural.enabled=false` | -55 / -50 / -45 |
| `lif.membraneTimeConstant` | s | 0.020 | Hypothesis | Explicit LIF fixture default; not MaleCNS calibration | `neural.enabled=false` | 0.010 / 0.020 / 0.040 |
| `lif.refractorySteps` | steps | 2 | Engineering approximation | Deterministic two-update refractory fixture contract | `neural.enabled=false` | 0 / 1 / 2 / 3 |
| `synapse.enabled` | bool | false | Engineering switch | Default closed because NT metadata is not mapped to sign; explicit fixture/stress enables CSR propagation | `synapse.enabled=false` | enabled / disabled |
| `benchmark.synapse.enabled` | bool | false | Technical test setting | Keeps short throughput test stable; not a biological claim | benchmark omitted | enabled stress run |

No M2 parameter maps neurotransmitter labels to excitatory/inhibitory sign or maps spikes to behavior, position, escape, or target commands.

## M3 headless fixture parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m3.world.dt` | s | 0.001 | Engineering approximation | Same deterministic 1 ms step contract as CPU LIF | `m3.enabled=false` | 0.0005 / 0.001 / 0.002 |
| `m3.world.bodyTickInterval` | neural ticks | 2 | Engineering approximation | Fixed 1 kHz neural / 500 Hz body-world fixture schedule | `m3.enabled=false` | 1 / 2 / 4 |
| `m3.world.mass` | kg | 1 | Engineering approximation | Unit-mass point-body fixture; no body calibration | `m3.enabled=false` | 0.5 / 1 / 2 |
| `m3.world.linearDamping` | 1/s | 0.4 | Engineering approximation | Numerical stability only; no flight claim | `m3.enabled=false` | 0 / 0.4 / 1 |
| `m3.sensory.currentScale` | current | 24000 | Engineering approximation | Makes the black-dot fixture cross the explicit LIF threshold | `sensoryEnabled=false` | 12000 / 24000 / 48000 |
| `m3.actuator.forceGain` | N/spike | 10 | Engineering approximation | Indexed fixture readout to force; not muscle calibration | `actuatorsEnabled=false` | 0 / 10 / 20 |
| `m3.actuator.torqueGain` | N·m/spike | 0.5 | Engineering approximation | Indexed fixture readout to torque; not muscle calibration | `actuatorsEnabled=false` | 0 / 0.5 / 1 |
| `m3.neural.fixtureWeights` | current | 20000 / 18000 / 16000 | Engineering approximation | Small sensory-to-readout fixture only; not MaleCNS sign inference | `synapsesEnabled=false` | fixed fixture sweep |

M3 values are intentionally not enabled for full-CNS runtime. No row maps neurotransmitter metadata to sign, and no row encodes a behavioral command or target.

## M1 ETL parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `etl.nodeFilter` | rule | `superclass != glia` | Measured | MaleCNS v1.0 body annotations; preserves all observed non-glia rows | `etl.enabled=false` | include/exclude glia comparison |
| `etl.edgeSource` | enum | `MaleCNS connectome weights` | Measured | Locked complete weights Feather in `ETL/malecns-manifest.json`; max-flow remains evidence-only | `etl.enabled=false` | fixed official table |
| `etl.weightFilter` | rule | positive official table weights | Engineering approximation | Rejects unusable runtime weights without inventing a biological threshold | `etl.enabled=false` | source-defined positive-weight sweep |
| `etl.duplicatePolicy` | rule | reject | Measured | Complete weights table contains unique directed pairs after endpoint filtering | `etl.enabled=false` | duplicate assertion |
| `etl.ntSource` | enum | `MaleCNS body neurotransmitters` | Measured | Locked NT Feather; consensus/predicted labels remain metadata only | `etl.enabled=false` | missing-value report |
| `etl.ntSelection` | rule | highest predicted confidence per body | Engineering approximation | Deterministic reduction of repeated NT predictions; no sign mapping | `etl.enabled=false` | first-row vs max-confidence comparison |

## M4 platform adapter parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m4.overlay.renderRate` | Hz | 60 | Engineering approximation | Native AppKit render timer; neural accumulator remains 1 kHz | overlay smoke flag omitted | 30 / 60 / 120 |
| `m4.input.mouseWeight` | 1 | 0.7 | Engineering approximation | Deterministic low-level geometry fixture mixture | adapter disabled | 0 / 0.7 / 1 |
| `m4.input.windowWeight` | 1 | 0.3 | Engineering approximation | Deterministic window-center contribution; not a semantic target | adapter disabled | 0 / 0.3 / 1 |
| `m4.snapshot.schema` | enum | `digital-fly.m4.snapshot.v1` | Engineering contract | Versioned Codable envelope with SHA-256 parameters | snapshot disabled | unknown-version rejection |

M4 input weights and overlay cadence are platform/engineering choices only. They
do not infer neurotransmitter sign, behavior, preference, or biological motor
calibration.

## M5 MaleCNS demo-circuit parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `demoCircuit.enabled` | bool | false | Engineering switch | Enables only the versioned six-node MaleCNS evidence artifact; not a full-CNS behavior model | `demoCircuit.enabled=false` | enabled / disabled |
| `demoCircuit.edgeWeight` | source count | official positive value | Measured input + engineering use | Exact weights are copied from locked MaleCNS v1.0 connectome JSONL; no threshold or rescaling in the artifact | `synapse.enabled=false` | source weights / explicit scale sweep |
| `demoCircuit.propagationSign` | enum | `positive` | Engineering approximation | Positive propagation is a technical fixture assumption; it is not inferred from NT labels | `synapse.enabled=false` | positive / disabled |
| `demoCircuit.delay` | neural steps | 1 | Engineering approximation | One uniform step is used only because this source does not provide validated path delays | `synapse.enabled=false` | 0 / 1 / 5 steps |
| `demoCircuit.ntMetadata` | enum | retained, sign unset | Measured metadata | Consensus/predicted NT and confidence are retained when present; no receptor-dependent sign mapping | `demoCircuit.enabled=false` | missing/null handling |
| `demoCircuit.sensoryBody` | body ID | 16394 | Engineering fixture role | `R1-R6_L` is exposed as a low-level indexed input role; no calibrated visual transducer is claimed | `demoCircuit.enabled=false` | indexed current injection |
| `demoCircuit.motorBody` | body ID | 804642 | Engineering fixture role | `TTMn_L` is exposed as a low-level indexed readout role; force/torque calibration remains disabled | `actuator.enabled=false` | readout only / disabled |

M5's artifact is a provenance-closed data/demo fixture, not a biological
calibration. The six endpoint IDs, stable runtime indices, exact positive
weights, source lines, NT metadata, input hashes and CC BY attribution are
serialized in `ETL/demo-circuit.json`. No supplemental max-flow weight is used
as a runtime edge.

## M6 six-node closed-loop parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m6.weightScale` | current / source weight | 16000 | Engineering approximation | Makes every locked positive edge exercise the explicit LIF fixture; not a biological calibration | `synapsesEnabled=false` | 8000 / 16000 / 32000 |
| `m6.synapsesEnabled` | bool | true | Engineering switch | Controls propagation of the locked positive edges; false leaves only sensory-node activity and does not infer NT sign | `false` | true / false |
| `m6.bodyTickInterval` | neural steps | 2 | Engineering approximation | 1 kHz neural stepping and 500 Hz body/world integration | fixed scheduler; no disable switch | 1 / 2 / 4 |
| `m6.actuator.forceGain` | N/spike | 0.01 | Engineering approximation | TTMn low-level readout to unit force; no muscle calibration | `actuatorsEnabled=false` | 0 / 0.01 / 0.02 |
| `m6.actuator.torqueGain` | N·m/spike | 0.001 | Engineering approximation | TTMn low-level readout to unit torque; no muscle calibration | `actuatorsEnabled=false` | 0 / 0.001 / 0.002 |

M6 uses the exact M5 artifact and retains NT metadata without mapping it to a
sign. The scale and actuator values are technical demo controls only.

## M7 lifecycle parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m7.neuralStep` | s | 0.001 | Engineering reuse | Reuses M6/M3 1 kHz neural clock; body/world remains 500 Hz | Pause menu | pause/resume lifecycle self-check |
| `m7.renderTimer` | Hz | 60 | Engineering approximation | AppKit timer drives sampling and catches up the fixed neural accumulator | Quit menu | short overlay smoke |
| `m7.persistence` | file | Application Support | Engineering mechanism | Atomic M6Snapshot only; no full runtime graph or preference/personality fields | missing file creates new state | restart suffix replay |

## M8 full MaleCNS organism parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m8.runtime.nodes` | nodes | 166700 | Measured runtime contract | `data/generated/full/runtime-manifest.json`; full MaleCNS CSR only | missing/wrong runtime fails | manifest/count rejection |
| `m8.runtime.edges` | directed edges | 25582938 | Measured runtime contract | `data/generated/full/runtime-manifest.json`; full-edge Metal path | missing/wrong runtime fails | manifest/count rejection |
| `m8.sensoryIndex` | runtime index | 5864 | Measured pathway mapping | Legacy direct-probe index for `R1-R6_L` body 16394; live M9 uses the reduced set below | sensory input disabled | inject 5864 vs 0/5 |
| `m8.motorIndex` | runtime index | 147865 | Measured pathway mapping | Historical `TTMn_L` body 804642 index; retained as one M10 readout for compatibility | actuators disabled | selected readout/lesion |
| `m8.motorIndices` | runtime indices | 147865 / 144432 / 145797 / 144620 / 145298 / 147588 | Measured pathway mapping | Six locked `vnc_motor` records used by the live M10 readout | actuators disabled | selected six-readout audit |
| `m8.synapsesEnabled` | bool | true | Engineering runtime switch | Live M8 uses raw source CSR weights with propagation enabled; no M6 scale | `false` only for isolation self-check | enabled / disabled |
| `m8.synapseCurrentPerCount` | current / raw source count | 15000 | Engineering approximation | Derived from live LIF `(threshold - restingPotential) / dt`; one source-count event crosses this LIF threshold; not an EPSP or MaleCNS physiology claim | `1.0` restores raw-count behavior; `0` removes synaptic current | 0 / 1 / derived live value |
| `m8.neuralStepPerDisplayTick` | steps | at most 1 | Engineering performance contract | Full-edge Metal is approximately 0.05–0.06 s/step; no realtime catch-up | pause lifecycle | one-step tick audit |
| `m8.bodyTickInterval` | neural steps | 2 | Engineering reuse | Reuses M3 neural/body multi-rate schedule while M11 integrates the live reduced body | actuators disabled | 1 / 2 / 4 |
| `m8.actuator.forceGain` | N/spike | 10 | Engineering approximation | M10 reduced set uses this shared signed body-force gain | `actuatorsEnabled=false` | 0 / 10 / 20 |
| `m8.actuator.torqueGain` | N·m/spike | 0.5 | Engineering approximation | M10 b1 channels use this signed yaw-torque gain | `actuatorsEnabled=false` | 0 / 0.5 / 1 |
| `m8.persistence` | JSON + binary | Application Support | Engineering mechanism | Small versioned envelope plus binary Metal neural buffers; no six-node reset fallback | missing file starts full graph | exact restore / malformed rejection |

M8 retains `M3World` as the compatibility/vision world and delegates live
pose/contact integration to M11 after the reduced six-channel M10 mapper; live
sensory injection is M9 rather than scalar-only M3 sensing.

## M9 directional sensory parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m9.vision.leftIndex` | runtime index | 5864 | Measured annotation | `R1-R6_L`, body 16394, locked `nodes.jsonl` runtime index | `vision_enabled=false` | left/right equal-distance stimulus |
| `m9.vision.rightIndex` | runtime index | 16036 | Measured annotation | `R1-R6_R`, body 27769, locked `nodes.jsonl` runtime index | `vision_enabled=false` | left/right equal-distance stimulus |
| `m9.motion.hseVsIndices` | runtime indices | 26 / 11 / 4 / 8 | Measured annotation | HSE_L/HSE_R and VS_L/VS_R real `visual_projection` records; body IDs 10034 / 10016 / 10006 / 10012 | `motion_enabled=false` | opposite mouse `vx` / `vy` |
| `m9.proprioception.joIndices` | runtime indices | 21508 / 94083 | Measured annotation | JO-EV1_L/JO-EV1_R body IDs 33970 / 126689; real `cb_sensory` records | `proprioception_enabled=false` | opposite body angular velocity |
| `m9.proprioception.snch10Indices` | runtime indices | 153617 / 155798 | Measured annotation | SNch10 L/R body IDs 811623 / 814353; real `vnc_sensory` records | `proprioception_enabled=false` | opposite world `body.velocity.x` |
| `m9.vision.scale` | current | 24000 | Engineering approximation | Reuses M3 sensory current scale after deterministic distance decay and hemifield split | `vision_enabled=false` | 12000 / 24000 / 48000 |
| `m9.motion.scale` | current / normalized world unit/s | 1000 | Engineering approximation | Half-wave body-frame normalized mouse velocity; no motion calibration is claimed | `motion_enabled=false` | 500 / 1000 / 2000 |
| `m9.proprioception.scale` | current / body unit/s | 1000 | Engineering approximation | Half-wave body angular velocity and world `body.velocity.x`; not a calibrated FeCO/JO model | `proprioception_enabled=false` | 500 / 1000 / 2000 |
| `m9.mouseVelocity` | normalized world units/s | measured each overlay tick; zero if unavailable | Engineering approximation | Screen px/s divided by `visibleFrame` dimensions; stored as M8 environment state, not M3Stimulus | `motion_enabled=false` | stationary / ±x / ±y |

M9 is a reduced left/right sensory interface, not a compound eye. The real
neuron IDs are measured annotations; all current scales, half-wave mappings,
body-frame choice, and the SNch10/JO assignments are explicitly engineering
approximations. M10 is a separate reduced motor interface; it does not claim
complete wing/leg biomechanics or biological calibration.

## M10 reduced multi-channel actuation parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m10.effector.ttmnLeft` | runtime/body ID | 147865 / 804642 | Measured annotation | `TTMn_L`, type `TTMn`, locked `nodes.jsonl` record; contributes `−Fx` | `ttmn_left_enabled=false` | left lesion |
| `m10.effector.ttmnRight` | runtime/body ID | 144432 / 800146 | Measured annotation | `TTMn_R`, type `TTMn`, locked `nodes.jsonl` record; contributes `+Fx` | `ttmn_right_enabled=false` | right lesion |
| `m10.effector.dlm` | runtime/body ID | 145797 / 801970 | Measured annotation | `DLMn a, b_L`, type `DLMn a, b`; engineering `+Fy` | `dlm_enabled=false` | DLM lesion |
| `m10.effector.dvm` | runtime/body ID | 144620 / 800412 | Measured annotation | `DVMn 1a-c_L`, type `DVMn 1a-c`; engineering `−Fy` | `dvm_enabled=false` | DVM lesion |
| `m10.effector.b1Left` | runtime/body ID | 145298 / 801310 | Measured annotation | `b1 MN_L`, type `b1 MN`; engineering `+torque` | `b1_left_enabled=false` | left b1 lesion |
| `m10.effector.b1Right` | runtime/body ID | 147588 / 804301 | Measured annotation | `b1 MN_R`, type `b1 MN`; engineering `−torque` | `b1_right_enabled=false` | right b1 lesion |
| `m10.actuator.forceGain` | N/spike | 10 | Engineering approximation | Reuses current M8 gain; no gain hike or biological calibration | `actuatorsEnabled=false` | 0 / 10 / 20 |
| `m10.actuator.torqueGain` | N·m/spike | 0.5 | Engineering approximation | Reuses current M8 gain; no gain hike or biological calibration | `actuatorsEnabled=false` | 0 / 0.5 / 1 |
| `m10.bodyFrameRotation` | transform | `+body.angle` | Engineering rule | Body-relative force is rotated into world coordinates before M11 plane integration | mapper disabled | 0 / π/2 / π |
| `m10.snapshot.schema` | enum | folded into `digital-fly.m14.snapshot.v1` | Engineering contract | M11 pose/contact and M14 conversion additions make older envelopes fail closed | snapshot load rejects mismatch | old / current envelope |

M10 is intentionally a reduced effector set. M6 and M7 remain frozen on the
old M3/M6 local/all-TTMn mapping; M11 legs, contact, wings, and micro-motion
are not part of DF-803.

## M11 reduced pose/contact parameters

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m11.gravity` | m/s² | 9.81 | Engineering approximation | Explicit downward height acceleration for the reduced universe; not a biological calibration | `gravity_enabled=false` | 0 / 9.81 / 19.62 |
| `m11.contactSpring` | N/m | 220 | Engineering approximation | Ground and wall penalty stiffness selected for stable 2 ms body ticks | `contact_enabled=false` | 110 / 220 / 440 |
| `m11.contactDamper` | N·s/m | 30 | Engineering approximation | Ground velocity response; prevents clamp-only sticking | `contact_enabled=false` | 15 / 30 / 60 |
| `m11.wallSpring` | N/m | 220 | Engineering approximation | Existing M3 x/y walls represented as vertical penalty contacts | `contact_enabled=false` | 110 / 220 / 440 |
| `m11.wallDamper` | N·s/m | 30 | Engineering approximation | Wall velocity response | `contact_enabled=false` | 15 / 30 / 60 |
| `m11.wallRestitution` | 1 | 0.25 | Engineering approximation | Signed wall rebound component | `contact_enabled=false` | 0 / 0.25 / 0.5 |
| `m11.contactEnabled` | bool | true | Engineering switch | Enables derived contact, spring/damper response, and wall response | `false` | true / false |
| `m11.pitchTorqueGain` | N·m/N | 0.05 | Engineering approximation | Small residual pitch coupling from signed DLM/DVM body-Y difference | `dlm_enabled=false` / `dvm_enabled=false` | 0 / 0.05 / 0.1 |
| `m11.proprioContactScale` | current | 1000 | Engineering approximation | Adds contact/height evidence to existing JO/SNch channels; no new neuron IDs | `proprioception_enabled=false` | 0 / 1000 / 2000 |
| `m11.snapshotSchema` | enum | `digital-fly.m14.snapshot.v1` | Engineering contract | Envelope contains complete M11 pose/contact plus M14 conversion identity and rejects old M11 versions | snapshot load rejects mismatch | old / current envelope |

M11 is a reduced 2.5D pose/contact layer. Gravity and contact are universe
rules; DLM/DVM-to-height and residual pitch are explicit engineering
couplings. It is not NeuroMechFly, does not add random motion, and does not
use an animation or semantic trajectory controller.

## M12 anti-fake-emergence audit flags

M12 adds no organism or actuator parameter. Its only new runtime entry point is
`--m12-self-check`; `scripts/m12-check.sh` runs it without loading the full
CSR graph and then performs the source audit. The audit's one-hot DOF check
uses the existing M10/M11 gains and does not calibrate them or change them.
State-dependence and biological behavior-distribution results remain explicit
N/A until evidence-gated plasticity and biological calibration exist.

## M13 full-graph activity evidence

M13 adds no live neural, sensory, actuator, or body gain. Its only new runtime
entry points are the probe-only `--m13-self-check` and
`--m13-activity-probe` flags; the latter writes the measured fixture after
loading the existing M8 graph once and restoring a Metal snapshot.

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m13.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Short left/right full-graph evidence run; not a live clock change | probe flag omitted | 8 / 32 / 64 |
| `m13.synapseCurrentPerCount` | current / raw source count | 1.0 | Engineering reporting unit | Records raw MaleCNS CSR counts; never applies the M6 `16000` fixture scale | probe flag omitted | fixed at 1.0 |
| `m13.probe.stimulusX` | normalized world units | −0.4 / +0.4 | Measured probe protocol | Equal-distance left/right hemifield intervention | probe flag omitted | fixed symmetric pair |

The M13 fixture reports activity and does not reinterpret silent motors as
biological failure or success. `CNS_DRIVEN_POSE` requires both measured M10
motor spikes and M11 pose divergence from the zero-motor expectation; gravity
or contact-only height changes do not satisfy that decision.

## M14 propagation-time synapse conversion

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m14.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Full-graph left/right snapshot/restore evidence run | probe flag omitted | 8 / 32 / 64 |
| `m14.conversion` | current / raw source count | 15000 | Engineering approximation | Live LIF field derivation; `dt * conversion = threshold - restingPotential` for one-count threshold crossing | `1.0` raw-count control; `0` no synaptic current | 0 / 1 / derived live value |
| `m14.networkBurst` | bool | measured | Engineering reporting rule | Explicit motor/path reset threshold in `docs/m14-synapse-current.md`; not a biological burst-rate claim | probe flag omitted | fixed documented rule |

M14 applies the conversion only during propagation in both CPU and Metal.
It does not rewrite `data/generated/full` CSR or copy M6's graph
`weightScale=16000` into the full graph.

## M15 source-neuron NT sign mapping

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m15.sign_mapping_enabled` | bool | true for live M8 | Measured annotation + literature table | Source signs are derived only from `nodes.jsonl` `nt.consensus_nt`; CSR weights stay positive | `false` passes all `+1` while retaining NT audit counts | enabled / all-positive fallback |
| `m15.ntSign` | sign | ACh `+1`; GABA/histamine/glutamate `−1`; unsigned `+1` fallback | Literature / literature approximation / hypothesis | ACh, GABA, and histamine use the locked literature table; glutamate `−1` is an insect-CNS approximation, not calibration; unsigned labels receive no invented modulator polarity | `sign_mapping_enabled=false` | mapping table unit test and locked-path audit |
| `m15.ntSignCounts` | nodes | measured at runtime | Measured annotation | Counts acetylcholine, gaba, histamine, glutamate, and unsigned consensus labels while streaming the 166,700 `nodes.jsonl` rows | runtime missing/malformed | full-node count and category sum |
| `m15.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Same left/right full-graph protocol as M14, with signs enabled and Metal snapshot/restore | probe flag omitted | 8 / 32 / 64 |
| `m15.lockedPathFirstHop` | runtime index | `5864 → 12974` | Measured annotation + literature table | Histamine source is `−1`; M15 reports target spike/membrane evidence instead of forcing the path to remain active | probe flag omitted | signed vs all-positive M14 control |

M15 does not add jitter, mouse-following, flight interpolation, hunger, gain
hikes, or a behavioral controller. The measured report must remain honest if
signed propagation silences the locked path or leaves motors quiet.

## M16 conductance reversal / PSP voltage bound

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m16.conductance_reversal_enabled` | bool | true for live M8; false for generic LIF | Engineering switch + literature synapse model | Converts stored CUBA current to rest-matched `g*(E_syn-V)` at integrate time | `false` restores explicit CUBA Euler | enabled / CUBA control |
| `m16.excitatory_reversal` | mV | 0 | Literature | Insect nicotinic ACh cation reversal used by this reduced LIF; not a MaleCNS patch measurement | reversal disabled | 0 / +10 |
| `m16.inhibitory_reversal` | mV | -80 | Literature approximation | GABA-A / histamine chloride reversal near −70 to −80 mV; chosen so rest driving force is 15 mV | reversal disabled | -70 / -80 / -90 |
| `m16.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Same left/right full-graph protocol as M15, with reversal on | probe flag omitted | 8 / 32 / 64 |
| `m16.synapticVoltageBound` | bool | measured | Engineering reporting rule | Locked-path recorded membrane ≥ `E_inh - 1 mV`; bounds CUBA hyperpolarization, not biological calibration | probe flag omitted | fixed documented rule |

M16 does not rewrite CSR weights, does not revert histamine to `+1`, and
does not add jitter or a force/torque hike. M13/M14/M15 probes force the
switch off so their fixtures keep their original scientific meaning. After
M17, the M16 activity probe also forces `split_conductance_enabled=false`
so this fixture remains single-buffer COBA.

## M17 split excitatory / inhibitory conductance

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---:|---|---|---|---|
| `m17.split_conductance_enabled` | bool | true for live M8; false for generic LIF | Engineering switch + literature synapse model | Stores rest-matched `I_exc` and `I_inh` in separate buffers so mixed input occupies both reversals in one step | `false` restores M16 single-buffer net-current COBA | enabled / single-buffer control |
| `m17.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Same left/right full-graph protocol as M16, with split on | probe flag omitted | 8 / 32 / 64 |
| `m17.mixedInputShunt` | bool | measured | Engineering reporting rule | Tiny mixed hop: single-buffer COBA spikes, split holds below threshold and ≥ `E_inh` | probe flag omitted | fixed documented rule |
| `m17.overlayVisible` | bool | measured | Engineering reporting rule | Plane `hypot(x,y) >= body_radius`; overlay floor, not a biological gait claim | probe flag omitted | fixed documented rule |

M17 does not rewrite CSR weights, does not revert histamine to `+1`, and
does not add jitter or a force/torque hike. M13/M14/M15 probes force CUBA;
the M16 probe forces single-buffer COBA. After M18, the M17 activity probe
also forces `lattice_enabled=false`. Silent or still-tiny pose is a
valid measurement.

## M18 photoreceptor lattice

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m18.lattice_enabled` | bool | true for live M8; false for M9 default | Engineering switch + measured R→L1 hex inheritance | Replaces two-cell hemifield vision with angular coverage on reconstructed R1-R6 | `false` restores M9 two-cell mapper | enabled / two-cell ablation |
| `m18.photoreceptor_current_scale` | current | 2000 | Engineering approximation | Per-cell CUBA injection sized to cross LIF threshold without copying 24000 onto every ommatidium | lattice disabled | 1000 / 2000 / 4000 |
| `m18.acceptance_angle` | rad | 5° | Literature scale | Drosophila interommatidial / acceptance order of magnitude | lattice disabled | 2.5° / 5° / 10° |
| `m18.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Static / expand / translate disks with motion and proprioception off | probe flag omitted | 8 / 32 / 64 |

M18 does not rewrite CSR weights, does not add a `looming` variable, and
does not change synapse conversion or force/torque. Hex coordinates come
from L1 `assignedOlHex`; angles are an engineering layout. M13–M17 probes
force the lattice off. After M19, the M18 activity probe also forces
`photoreceptor_rate_encoding_enabled=false` and `photoreceptor_current_scale=2000`.

## M19 photoreceptor rate encoding

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m19.photoreceptor_rate_encoding_enabled` | bool | true for live M8; false for M9 default | Engineering switch | Drops extra distance decay and sizes coverage=1 current to reach threshold in 5 ms | `false` restores M18 `2000 * distance_decay * coverage` | enabled / M18 geometry control |
| `m19.photoreceptor_current_scale` | current | ≈3391 | Engineering approximation | `(V_th-V_rest)/(tau*(1-exp(-5 ms/tau)))`; spike-rate stand-in for graded PR output | rate encoding disabled | 5 ms / 10 ms first-spike |
| `m19.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Same static/expand/translate disks as M18, with rate encoding on | probe flag omitted | 8 / 32 / 64 |

M19 does not rewrite CSR weights, does not add a `looming` variable, and
does not change synapse conversion or force/torque. Silent motors remain a
valid measurement. After M20, the M19 activity probe forces
`photoreceptor_dark_object_enabled=false` and `lmc_off_enabled=false`.

## M20 dark-object polarity and LMC OFF

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m20.photoreceptor_dark_object_enabled` | bool | true for live M8; false for M9 default | Engineering switch + literature polarity | Covered R1-R6 current is zero so a disk is a dark occlusion, not a bright ON flash or a bright annulus | `false` restores M19 bright-disk R current | enabled / M19 bright control |
| `m20.lmc_off_enabled` | bool | false for live M8 after M24; true for M20 probe; false for M9 default | Engineering switch + literature LMC OFF | Injects coverage-proportional current into the mapped L1 as a spike-rate stand-in for LMC depolarization when histamine falls (Laughlin & Hardie 1978; Hardie 1989; Yang et al. 2016) | `false` restores no L1 front-end current | enabled / L1-off ablation |
| `m20.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Same static/expand/translate disks as M19, with dark object and LMC OFF on | probe flag omitted | 8 / 32 / 64 |

M20 does not rewrite CSR weights, does not map glutamate or histamine to a
new sign, does not add a `looming` variable, and does not change synapse
conversion or force/torque. No full-field background illuminant is modeled,
because lighting every R1-R6 cell would clamp L1 via histamine. Silent Tm2
and silent motors remain valid: locked L1 `consensus_nt` is glutamate.
After M21, the M20 activity probe forces `l2_off_enabled=false`.

## M21 L2 OFF

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m21.l2_off_enabled` | bool | true for live M8; false for M9 default | Engineering switch + measured R→L2 + literature OFF | Injects coverage-proportional current into mapped L2 (all acetylcholine) as a spike-rate stand-in for L2 depolarization when histamine falls | `false` restores M20 L1-only OFF | enabled / L2-off ablation |
| `m21.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Same static/expand/translate disks as M20, with L2 OFF on | probe flag omitted | 8 / 32 / 64 |

M21 does not rewrite CSR weights, does not map glutamate to `+1`, does not
add a `looming` variable, and does not change synapse conversion or
force/torque. The M21 fixture recorded locked Tm2=1 and motor spikes,
but locked LC4 stayed silent; those motor/GF spikes are not locked-path
evidence. Silent Tm2 remains a valid future result. After M22, the M21
activity probe keeps `height=0` at `x=-0.4`.

## M22 path-aligned dark disk

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m22.stimulus.height` | world units | 0 | Engineering geometry + measured locked elevation | Lets lattice coverage compare `cell.elevation` with `atan2(Δz, planar)` so a dorsal ommatidium can be hit | omit / `0` restores M18–M21 planar disks | height 0 / locked-ray height |
| `m22.probe.ray_distance` | world units | 0.4 | Measured probe protocol | 3D distance along locked R 5864 viewing ray, inside `sensoryRange=0.8` | probe flag omitted | 0.2 / 0.4 / 0.6 |
| `m22.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Path-aligned static/expand/translate dark disks with L2 OFF on | probe flag omitted | 8 / 32 / 64 |

M22 does not rewrite CSR weights, does not map glutamate to `+1`, does not
add a `looming` variable, and does not change synapse conversion or
force/torque. Locked Tm2 `66368` strongest input is L2 `13069` weight 105
acetylcholine. Silent locked Tm2 and silent locked LC4 remain valid.

## M23 one-column lattice override

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m23.lattice.column_subset` | probe-only lattice | nil | Engineering isolation | Keeps one photoreceptor row and rebuilds index sets for probe-only `lattice_override` | nil override restores full lattice | locked R 5864 / fixture R 20 |
| `m23.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Path-aligned static disk on locked ray with L2 OFF on | probe flag omitted | 8 / 32 / 64 |

M23 does not rewrite CSR weights, does not map glutamate to `+1`, does not
add a `looming` variable, does not change synapse conversion or force/torque,
and does not turn live M8 into one-column vision. Silent locked Tm2 and silent
locked LC4 remain valid. After M24, live M8 sets `lmc_off_enabled=false`; M20–M23
activity probes pin `lmc_off_enabled=true` where they did before.

## M24 L2-only OFF live default

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m24.lmc_off_enabled` | bool | false for live M8; true for M20–M23 probes and M24 `both` | Engineering switch + M23 column evidence | Live stops L1 OFF stand-in injection; CSR L1→Tm2 glutamate edge unchanged; M20 still measures L1 OFF by forcing the flag on | `true` restores M23 full-lattice L1 OFF injection | enabled / L1-off ablation |
| `m24.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Path-aligned static disk on locked R 5864 with L2 OFF on | probe flag omitted | 8 / 32 / 64 |

M24 does not rewrite CSR weights, does not map glutamate to `+1`, does not
add a `looming` variable, does not change synapse conversion or force/torque,
and does not turn live M8 into one-column vision. Silent locked Tm2 and silent
locked LC4 remain valid.

## M25 Tm2→LC4 probe-only isolation

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m25.sensory_inputs_override` | probe-only `[SensoryInput]` | nil for live | Engineering switch | M25 `tm2_inject` bypasses M9 and injects `rate_current` onto locked Tm2 66368; cannot combine with `sensory_current_override` | omit override | arbitrary indexed current |
| `m25.probe.steps` | neural steps / condition | 32 | Measured probe protocol | Compare full_l2, column_l2, tm2_inject on locked path | probe flag omitted | 8 / 32 / 64 |

M25 does not rewrite CSR weights, does not map glutamate to `+1`, does not
add a `looming` variable, does not change synapse conversion or force/torque,
and does not turn live M8 into one-column vision. Silent locked LC4 on
`tm2_inject` remains valid. After M26, the M25 activity probe pins
`synapse_current_per_count` to `one_count_threshold_current`.

## M26 one-mV-per-event live conversion

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `lif.one_millivolt_event_current` | current | `1/dt` (≈1000) | Engineering approximation | Live M26: one raw weight-1 event contributes `dt*I≈1 mV`; not EPSP calibration | pin to `one_count_threshold_current` | 1000 / 15000 |
| `lif.one_count_threshold_current` | current | `(threshold-rest)/dt` (≈15000) | Engineering approximation | M14 threshold-crossing rule; pinned on M14–M25 probes | live uses `one_millivolt_event_current` | 1000 / 15000 |
| `m26.probe.steps` | neural steps / condition | 32 | Measured probe protocol | hot=threshold conversion vs cool=live 1 mV/event on Tm2 inject | probe flag omitted | 8 / 32 / 64 |

M26 does not rewrite CSR weights, does not flip NT signs, does not reduce
`rate_current`, does not add a `looming` variable, and does not raise
force/torque. Silent LC4 on cool remains valid.

## M27 synaptic tau evidence gate

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `lif.synaptic_tau` | seconds | `0` live and generic LIF | Instantaneous (this-step discard) | M27 measured 0.005 s on the 1 mV visual path; L1 41→441 vetoed live persistence | `M27Constants.literature_synaptic_tau=0.005` remains probe-only | 0 / 0.005 |
| `m27.literature_synaptic_tau` | seconds | 0.005 | Literature-order | Named constant in `M27Constants`; not tuned for LC4 gain | n/a | fixed |
| `m27.probe.steps` | neural steps / condition | 32 | Measured probe protocol | tm2_tau0/5 + full_tau0/5 at live 1 mV/event | probe flag omitted | 8 / 32 / 64 |

M27 does not rewrite CSR weights, does not flip NT signs, does not reduce
`rate_current`, does not add a `looming` variable, and does not raise
force/torque. Live `synaptic_tau` stays 0 after the L1 fanout veto. M14–M26
activity probes pin `synaptic_tau=0` so fixture JSON stays valid.

## M28 synapse weight cap evidence gate

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `lif.synapse_weight_cap` | contact count | `15` live after M28 probe | Threshold-derived cap enabled | M28 measured cap=15 cooled `full_raw` burst (20→12 motors) without L1 explosion (41→23) | `0` disables cap (raw CSR weights) | 0 / 15 |
| `m28.threshold_weight_cap` | contact count | `one_count_threshold_current / synapse_current_per_count` (≈15) | Named derivation | Rest→threshold mV at live 1 mV/count; not tuned for LC4 | n/a | fixed |
| `m28.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full_raw/column_raw/full_cap/tm2_cap at live 1 mV/event | probe flag omitted | 8 / 32 / 64 |

M28 does not rewrite CSR weights, does not flip NT signs, does not enable
`synaptic_tau`, does not reduce `rate_current`, does not add a `looming`
variable, and does not raise force/torque. M14–M27 activity probes pin
`synapse_weight_cap=0` and `synaptic_tau=0` so fixture JSON stays valid.

## M29 Tm2 fanout probe-only graph override

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m29.graph_override` | probe-only CSR | nil for live | Engineering isolation | M29 `tm2_lc4` keeps only Tm2→LC4 via `CSRGraph.restricting_outgoing`; in-memory copy, CSR files unchanged | nil override restores full runtime graph | Tm2 66368 → LC4 135368 only |
| `m29.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/column/tm2_all/tm2_lc4 at live cap=15, tau=0, 1 mV/event | probe flag omitted | 8 / 32 / 64 |

M29 does not rewrite CSR files, does not lesion Tm2 live, does not flip NT
signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not add a `looming` variable, and does not raise
force/torque. Silent LC4 remains valid. Motors are not an escape claim.

## M30 Tm2 population → LC4 probe-only graph override

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m30.incoming_edges` | probe-only CSR scan | nil for live | Engineering anatomy query | M30 lists all sources synapsing onto locked LC4; intersected with Tm2 type list from `nodes.jsonl` | not used live | LC4 135368 |
| `m30.graph_override` | probe-only CSR | nil for live | Population Tm2→LC4 isolation | M30 `tm2_pop` keeps only Tm2→LC4 for each source in the population via `restricting_outgoing(allowed:)`; in-memory copy, CSR files unchanged | nil override restores full runtime graph | 37 Tm2 → LC4 135368 |
| `m30.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/column/tm2_one/tm2_pop at live cap=15, tau=0, 1 mV/event | probe flag omitted | 8 / 32 / 64 |

M30 does not rewrite CSR files, does not make population inject live, does not
lesion Tm2 live, does not flip NT signs, does not enable `synaptic_tau`, does
not retune cap, does not reduce `rate_current`, does not add a `looming`
variable, and does not raise force/torque. Silent LC4 remains valid on visual
conditions. Motors are not an escape claim. Population LC4 firing in `tm2_pop`
is probe-only evidence, not live anatomy.

## M31 L2→Tm2 recruitment probe-only L2 inject

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m31.l2_onto_pop_scan` | probe-only CSR scan | nil for live | Engineering anatomy query | M31 scans lattice L2 outgoing edges once for targets in the 37 Tm2 onto LC4; no per-Tm2 `incoming_edges` | not used live | LC4 135368 population |
| `m31.l2_inject_override` | probe-only sensory | nil for live | L2 recruitment isolation | M31 `l2_driven` / `l2_onto_pop` inject mapped or pop-targeting L2 at `rate_current` with vision/lattice off | live never injects extra L2 | locked L2 13069 |
| `m31.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/column/l2_driven/l2_onto_pop at live cap=15, tau=0, 1 mV/event | probe flag omitted | 8 / 32 / 64 |

M31 does not rewrite CSR files, does not make L2 inject live, does not lesion
Tm2 live, does not flip NT signs, does not enable `synaptic_tau`, does not
retune cap, does not reduce `rate_current`, does not add a `looming`
variable, and does not raise force/torque. Silent LC4 remains valid.
Motors are not an escape claim. L2 inject conditions are probe-only evidence,
not live anatomy.

## M32 per-Tm2 L2-input audit

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m32.audit_tm2_l2_inputs` | probe-only CSR scan | nil for live | Engineering anatomy query | M32 scans lattice L2 outgoing edges once per Tm2 in the 37 onto LC4; accumulates `l2_in_count`, `l2_in_weight_sum`, and L2 source set | not used live | LC4 135368 population |
| `m32.l2_inject_override` | probe-only sensory | nil for live | L2 recruitment isolation | M32 `l2_onto_pop` injects every pop-targeting L2 at `rate_current` with vision/lattice off | live never injects extra L2 | locked L2 13069 |
| `m32.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/column/l2_onto_pop at live cap=15, tau=0, 1 mV/event | probe flag omitted | 8 / 32 / 64 |

M32 does not rewrite CSR files, does not make L2 inject live, does not lesion
Tm2 live, does not flip NT signs, does not enable `synaptic_tau`, does not
retune cap, does not reduce `rate_current`, does not add a `looming`
variable, and does not raise force/torque. Silent LC4 remains valid.
Motors are not an escape claim. Per-Tm2 classification is probe-only evidence,
not live anatomy.

## M33 FOV coverage audit for l2_not_driven Tm2 L2 sources

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m33.angular_distance` | radians | n/a | Engineering geometry helper | `M18LatticeMapper.angular_distance` shares wrap/hypot math with mapper coverage | not used live | locked R 5864 ray |
| `m33.l2_fov_audit` | probe-only lattice scan | nil for live | FOV vs mapper gap | M33 audits each `l2_not_driven` Tm2 L2 source: `min_angular_distance`, `in_fov`, `has_r_mapping` vs full-radius stimulus | not used live | 18 Tm2 onto LC4 |
| `m33.probe.stimulus_radius` | world units | 0.04 live; 0.08/0.16 probe-only | Measured probe protocol | full/mid/wide path-aligned disks at live cap=15, tau=0, acceptance 5° | live M3Stimulus default stays 0.04 | 0.04 / 0.08 / 0.16 |
| `m33.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/mid/wide at live neural params | probe flag omitted | 8 / 32 / 64 |

M33 does not rewrite CSR files, does not enlarge live stimulus radius or
acceptance even if wider probe disks recruit more Tm2, does not make L2 inject
live, does not lesion Tm2 live, does not flip NT signs, does not enable
`synaptic_tau`, does not retune cap, does not reduce `rate_current`, does not
add a `looming` variable, and does not raise force/torque. Silent LC4 remains
valid. Motors are not an escape claim. Wider-disk recruitment is documented
only; parent must stop for a human geometry decision.

## M34 driven-L2 subthreshold audit

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m34.audit_tm2_drive` | probe-only CSR scan | nil for live | Engineering anatomy query | M34 scans lattice L1+L2 outgoing edges once per Tm2 onto LC4; accumulates max L2/L1 weights, cap-edge count, fan-in sums | not used live | LC4 135368 population |
| `m34.l2_spiked_inject` | probe-only sensory | nil for live | Spiked-L2 recruitment isolation | M34 `l2_spiked` injects every lattice L2 that spiked ≥1 on `full` at `rate_current` with vision/lattice off | live never injects extra L2 | full spiked L2 set |
| `m34.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/column/l2_spiked at live cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 8 / 32 / 64 |

M34 does not rewrite CSR files, does not enlarge live stimulus radius, does not
make L2 inject live, does not lesion Tm2 live, does not flip NT signs, does not
enable `synaptic_tau`, does not retune cap, does not reduce `rate_current`, does
not add a `looming` variable, and does not raise force/torque. Silent LC4 remains
valid. Motors are not an escape claim. Cap=15 equalizes weights ≥15; recruited vs
subthreshold separation is measured on spiked-L2 count and membrane_min, not on
unique heavy-edge advantage.

## M35 driven-L2 spike gap

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m35.l2_drive_audit` | probe-only per-driven-L2 | nil for live | Engineering coverage query | M35 records each mapper-driven L2 on `full`: max current, coverage ratio, spike count, membrane min, CSR targets onto pop/subthreshold/recruited Tm2 | not used live | full driven L2 set |
| `m35.silent_l2_inject` | probe-only sensory | nil for live | Silent-L2 threshold isolation | M35 `silent_l2` injects every mapper-driven L2 that did not spike on `full` at full `rate_current` with vision/lattice off | live never injects extra L2 | silent driven L2 set |
| `m35.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/column/silent_l2 at live cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 8 / 32 / 64 |

M35 does not rewrite CSR files, does not enlarge live stimulus radius, does not
make L2 inject live, does not raise live `rate_current`, does not lesion Tm2
live, does not flip NT signs, does not enable `synaptic_tau`, does not retune
cap, does not add a `looming` variable, and does not raise force/torque. Silent
LC4 remains valid. Motors are not an escape claim. Boosting silent L2 to full
rate_current in `silent_l2` is probe-only coverage-vs-threshold evidence; any
live `rate_current` change is a human gain decision.

## M36 visual-path Tm2→LC4 hop isolation

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m36.hop_graph_override` | probe-only CSR | nil for live | Tm2→LC4 hop isolation | M36 `restricting_outgoing(allowed:)` on all 37 Tm2 onto LC4 keeping only LC4 135368 | live never restricts fanout | full vs full_hop LC4 |
| `m36.probe.steps` | neural steps / condition | 32 | Measured probe protocol | full/column/full_hop/column_hop at live cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 8 / 32 / 64 |

M36 does not rewrite CSR files, does not enlarge live stimulus radius, does not
lesion Tm2 live, does not flip NT signs, does not enable `synaptic_tau`, does
not retune cap, does not reduce `rate_current`, does not add a `looming` variable,
does not raise force/torque, and does not keep hop-only anatomy as live default.
Silent LC4 remains valid. Motors are not an escape claim. `fanout_lc4=true` means
live visual LC4 was not driven by the isolated hop alone; any live anatomy change
requires explicit human evidence.

## M37 live visual pose vs dark vs hop

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m37.hop_graph_override` | probe-only CSR | nil for live | Same M36 hop isolation on full_hop | M37 `restricting_outgoing(allowed:)` on all 37 Tm2 onto LC4 keeping only LC4 135368 | live never restricts fanout | full_hop pose vs full |
| `m37.dark_azimuth_offset` | radians | π | Opposite-ray dark control | M37 `dark` uses locked R azimuth + π, same elevation, radius 0.04 | not used live | dark L2 driven count |
| `m37.locomotion_residual_threshold` | world units | 0.001 | Residual vs locomotion gate | M37 `residual_not_locomotion` when visual_pose and max planar motor pose delta < 1 mm | report-only | measured full Δx≈10⁻⁴ |
| `m37.probe.steps` | neural steps / condition | 32 | Measured probe protocol | dark/full/full_hop (+ optional mirror) at live cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 8 / 32 / 64 |

M37 does not rewrite CSR files, does not enlarge live stimulus radius, does not
lesion Tm2 live, does not flip NT signs, does not enable `synaptic_tau`, does
not retune cap, does not reduce `rate_current`, does not add a `looming` variable,
does not raise force/torque, and does not keep hop-only anatomy as live default.
Silent LC4 remains valid. Motors are not locomotion. Measured `CNS_DRIVEN_POSE=YES`
with Δx≈10⁻⁴ is residual under M14 conversion, not natural movement. Raising
`motorForceGain` / torque requires an explicit human decision — do not auto-apply.

## M38 antagonistic motor isolation vs impulse

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m38.motor_channel_lesion` | probe-only bool flags | all true for live | Lesion gates M10/M11 actuation only | M38 sets `ttmn_*_enabled` etc. on probe `M8Configuration` copies; live `M8Configuration()` unchanged | live never lesions channels | ttmn_left_only vs full plane |
| `m38.locomotion_residual_threshold` | world units | 0.001 | Residual vs locomotion gate | M38 `residual_not_locomotion` when neither left_only nor long_full plane ≥ 1 mm | report-only | measured plane magnitudes |
| `m38.probe.standard_steps` | neural steps | 32 | Measured probe protocol | full / ttmn_left_only / ttmn_right_only at live cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 32 |
| `m38.probe.long_steps` | neural steps | 128 | Time accumulation probe | long_full only; local M38 guard max 128 | probe flag omitted | 128 |

M38 does not rewrite CSR files, does not enlarge live stimulus radius, does not
lesion motor channels live, does not flip NT signs, does not enable `synaptic_tau`,
does not retune cap, does not reduce `rate_current`, does not raise force/torque,
and does not unfreeze M6/M7 fake behavior. Lesion flags zero actuation of disabled
channels but still count neural spikes in `motor_spike_counts`. Raising
`motorForceGain` / torque requires an explicit human decision — do not auto-apply.

## M39 windowed locked-path vs motor accumulation

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m39.probe.steps` | neural steps | 128 | Measured probe protocol | full / hop at live cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m39.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m39.probe.hop_graph` | probe-only graph_override | off for live | Tm2 fanout isolation | M36-style `restricting_outgoing` keep 37 Tm2→LC4 only | live never restricts | hop vs full late motors |

M39 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, and does not unfreeze M6/M7 fake behavior.
Per-window `l2_driven_count` is unique within that window only. `force_hike_still_human`
is always true in the report — do not auto-apply force hikes from probe duration data.

## M40 locked-chain isolation of late motor aftershock

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m40.probe.steps` | neural steps | 128 | Measured probe protocol | full / hop / chain at live cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m40.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m40.probe.hop_graph` | probe-only graph_override | off for live | Tm2 fanout isolation | M36-style `restricting_outgoing` keep 37 Tm2→LC4 only | live never restricts | hop vs full late motors |
| `m40.probe.chain_graph` | probe-only graph_override | off for live | LC4/GF fanout isolation | hop + LC4→GF only + GF→TTMn_left only | live never restricts | chain vs hop late motors |
| `m40.probe.locked_ttmn_left_index` | runtime index | 147865 | Measured pathway mapping | locked TTMn_L readout in windows | report-only | TTMn_L spike sums |

M40 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, and does not unfreeze M6/M7 fake behavior.
`force_hike_still_human` is always true — do not auto-apply force hikes from probe data.

## M41 motor presynaptic audit after locked-path silence

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m41.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m41.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m41.probe.union_readout_ceiling` | source count | 5000 | Probe readout budget | full union if ≤5000 else locked path + lattice L1/L2 + top-256 \|weight\| per motor | report-only | truncation policy |
| `m41.probe.top_sources_per_window` | count | 10 | Report cap | w0 and w1 only | report-only | top late drivers |
| `m41.probe.locked_path_audit_indices` | runtime indices | 13069,66368,135368,6,147865 | Measured pathway mapping | always included in truncated readout set | report-only | locked_path_always_included |

M41 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, and does not unfreeze M6/M7 fake behavior.
`force_hike_still_human` is always true — do not auto-apply force hikes from probe data.

## M42 locked-path persistence vs L1→Tm2 shunt

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m42.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full vs l1_cut at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m42.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m42.probe.l1_cut_graph` | probe-only graph_override | off for live | L1→Tm2-pop shunt removal | `restricting_outgoing_except` on lattice L1 sources onto 37 Tm2 onto LC4 | live never restricts | l1_cut vs full late Tm2/LC4 |
| `m42.probe.l1_tm2_edges_removed` | edge count | measured | CSR scan | only L1 with direct edge to Tm2-pop are cut | report-only | pass gate > 0 |

M42 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion L1 anatomy, and does
not unfreeze M6/M7 fake behavior. `force_hike_still_human` and `l1_cut_is_probe_only`
are always true.

## M43 Tm2-afferent L2 persistence after w0

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m43.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m43.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m43.probe.tm2_afferent_l2` | lattice L2 set | CSR scan | L2 outgoing ∩ 37 Tm2 onto LC4 | `classify_tm2_afferent_l2` on lattice.l2_index_set | report-only | pass gate non-empty |
| `m43.probe.locked_tm2_afferent_l2` | lattice L2 set | CSR scan | L2 with edge onto locked Tm2 66368 | subset of tm2_afferent_l2 | report-only | includes L2 13069 |
| `m43.probe.w0_spiking_driven_l2` | lattice L2 set | measured in w0 | mapper-driven ∩ spiked in w0 | computed during 128-step run | report-only | w0_l2_repeat boolean |

M43 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion anatomy, and does
not unfreeze M6/M7 fake behavior. `force_hike_still_human` is always true.

## M44 locked Tm2 excitation vs inhibition by window

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m44.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m44.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m44.probe.locked_tm2_incoming` | CSR scan | incoming_edges(66368) | classify exc/inh by runtime.source_signs | once at probe start | report-only | in_degree + edge counts |
| `m44.probe.readout_ceiling` | source count | 5000 | Truncation threshold | full union when in_degree ≤ 5000 | report-only | truncated boolean |
| `m44.probe.truncation_policy` | audit policy | top-256 \|weight\| + L1/L2 + locked path | when union > 5000 | M41-style | report-only | audited source counts |

M44 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion anatomy, and does
not unfreeze M6/M7 fake behavior. `force_hike_still_human` is always true.

## M45 probe-only inhibitory cut onto locked Tm2

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m45.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full vs inh_cut at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m45.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m45.probe.inh_cut_graph` | probe-only graph_override | off for live | inhibitory shunt onto locked Tm2 | `restricting_outgoing_except` on 45 inh sources onto 66368 | live never restricts | inh_cut vs full late Tm2/LC4 |
| `m45.probe.inh_edges_removed` | CSR edges | 45 measured | inhibitory incoming onto 66368 | M44 `incoming_graph.inhibitory_incoming_edge_count` | report-only | in_degree 57→12 |

M45 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
and does not unfreeze M6/M7 fake behavior. `force_hike_still_human` and
`inh_cut_is_probe_only` are always true.

## M46 probe-only inhibitory cut onto all 37 Tm2-pop

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m46.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full vs inh_cut vs inh_cut_pop at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m46.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m46.probe.inh_cut_pop_graph` | probe-only graph_override | off for live | inhibitory shunt onto 37 Tm2-pop | `restricting_outgoing_except` on union of inh sources onto any of 37 Tm2 | live never restricts | inh_cut_pop vs full late Tm2-pop/LC4 |
| `m46.probe.inh_edges_removed_pop` | CSR edges | measured | inhibitory incoming onto 37 Tm2-pop | union of inh sources from `source_signs` per Tm2 target | report-only | vs inh_edges_removed_locked (45) |

M46 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
and does not unfreeze M6/M7 fake behavior. `force_hike_still_human` and
`inh_cut_is_probe_only` are always true.

## M47 probe-only recruited-4 Tm2 inh cut + GF afferent windows

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m47.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full vs inh_cut_recruited vs inh_cut_pop at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m47.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m47.probe.recruited_tm2_indices` | neuron indices | measured w0 | w0 Tm2-pop spikers from full | expected {60991,66368,138869,140488} from M32 | report-only | recruited_matches_expected |
| `m47.probe.inh_cut_recruited_graph` | probe-only graph_override | off for live | inhibitory shunt onto w0-recruited Tm2 | `restricting_outgoing_except` on union of inh sources onto recruited set | live never restricts | vs inh_cut_pop edge count |
| `m47.probe.inh_edges_removed_recruited` | CSR edges | measured | inhibitory incoming onto recruited Tm2 | union of inh sources from `source_signs` per recruited target | report-only | vs inh_edges_removed_pop (1918) |
| `m47.probe.gf_afferent_audit` | readout indices | measured | GF incoming classified by `source_signs` | top-256 abs weight + LC4 135368 if in_degree > 5000 | report-only | exc_gf vs inh_gf per window |

M47 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
and does not unfreeze M6/M7 fake behavior. `force_hike_still_human` and
`inh_cut_is_probe_only` are always true.

## M48 probe-only late-active inhibitory subset onto Tm2-pop

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m48.probe.steps` | neural steps | 128 | Measured probe protocol | live visual full vs inh_cut_late at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 |
| `m48.probe.window_size` | neural steps | 32 | Window partition | four windows w0–w3 cover 0–127 | report-only | window sum audit |
| `m48.probe.pop_inhibitory_sources` | neuron indices | measured CSR | union inh sources onto 37 Tm2-pop | `collect_inhibitory_sources_onto_tm2_pop` | report-only | vs M46/M47 pop count (420) |
| `m48.probe.late_inh_sources` | neuron indices | measured w1–w3 | pop inh sources with ≥1 spike in w1–w3 on full | readout during full run | report-only | late_inh_source_count vs 420 |
| `m48.probe.inh_cut_late_graph` | probe-only graph_override | off for live | late-active pop inh onto 37-set | `restricting_outgoing_except` | live never restricts | late_inh_edges_removed vs 1918 pop |

M48 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
and does not unfreeze M6/M7 fake behavior. `force_hike_still_human` and
`inh_cut_is_probe_only` are always true.

## M49 live mouse visual-sphere mapping

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m49.live.ray_distance` | world units | 0.4 | M22 locked-path probe | same 3D distance as path-aligned probes | n/a (live adapter) | 0.4 |
| `m49.live.stimulus_radius` | world units | 0.04 | unchanged live disk | not enlarged for FOV; completes M22 height wiring | n/a | 0.04 |
| `m49.live.elevation_clamp` | radians | π/2 − 0.05 | engineering clamp | keeps elevation finite below ±π/2 and reachable for locked R ≈74° | n/a | ±1.52 |
| `m49.live.azimuth_scale` | radians | π | engineering mapping | `azimuth = wrap_angle(x * π)` from 0.7/0.3 mixture | n/a | π |
| `m49.live.elevation_scale` | radians | π/2 | engineering mapping | `elevation = y * (π/2)` before clamp | n/a | π/2 |

M49 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
does not add looming semantics, and does not unfreeze M6/M7 fake behavior. Overlay
still advances one neural step per display tick.

## M50 probe-only adapter coverage of locked R 5864

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m50.probe.steps` | neural steps | 32 | Measured probe protocol | four conditions at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 32 |
| `m50.probe.invert_geometry` | probe helper | M50Runner only | wrap azimuth then invert live 0.7/0.3 mix | never edits `M4InputAdapter` | live adapter unchanged | adapter_locked_aim |
| `m50.probe.conditions` | report keys | 4 measured | locked_ray + 3 adapter fixtures | no graph_override | report-only | vs M37 full |

M50 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
does not add looming semantics, and does not unfreeze M6/M7 fake behavior. Overlay
still advances one neural step per display tick. `force_hike_still_human` and
`live_mapping_unchanged` are always true. Measured:
`adapter_can_aim_locked=true` after wrapping −193° → +167° (4.8° inside FOV).
Do not expand the ±0.9 mix. Equatorial/dorsal center mouse still miss.

## M51 probe-only stimulus re-entry ON-OFF-ON

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m51.probe.steps` | neural steps | 96 | Measured probe protocol | 3×32 windows at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 96 |
| `m51.probe.windows` | window keys | on1/off/on2 | ON-OFF-ON re-entry vs held_on control | `setStimulus` at steps 32 and 64 | report-only | reenter |
| `m51.probe.conditions` | report keys | 2 measured | reenter + held_on | no graph_override | report-only | vs M39 held LC4 silent |

M51 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
does not edit `M4InputAdapter`, does not add looming semantics, and does not
unfreeze M6/M7 fake behavior. Overlay still advances one neural step per display tick.
`force_hike_still_human` and `live_anatomy_unchanged` are always true. If
`second_presentation_repeats_hop` is false the probe still passes — do not hike
force or cut inh from that measurement.

## M52 probe-only recovery re-entry longer OFF gap

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m52.probe.off_durations` | neural steps | 128, 256 | Measured probe protocol | ON 32 + OFF 128/256 + ON 32 at cap=15, tau=0, 1 mV/event, radius 0.04 | probe flag omitted | 128 vs 256 |
| `m52.probe.windows` | window keys | on1/off/on2/off_last_32 | Longer dark gap vs M51 32-step OFF | `setStimulus` at OFF/ON2 boundaries | report-only | reenter_128, reenter_256 |
| `m52.probe.conditions` | report keys | 2 measured | reenter_128 + reenter_256 | no graph_override | report-only | vs M51 reenter |

M52 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
does not edit `M4InputAdapter`, does not add looming semantics, and does not
unfreeze M6/M7 fake behavior. Overlay still advances one neural step per display tick.
`force_hike_still_human` and `live_anatomy_unchanged` are always true. If
`recovery_unlocks_hop` is false the probe still passes — do not hike force or cut
inh from that measurement.

## M53 probe-only minimum ranked late-inh subset onto Tm2-pop

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m53.probe.ranking` | spike counts | w1–w3 on full | late-spiking pop inh ranked | count desc, index asc | report-only | ranked_source_indices |
| `m53.probe.search_k` | source count | measured min_k | exponential + binary search | top-k prefix cut | probe flag omitted | search_trials |
| `m53.probe.inh_cut_min_graph` | probe-only graph_override | off for live | top-k ranked pop inh onto 37-set | `restricting_outgoing_except` | live never restricts | min_edges_removed vs M48 1156 |

M53 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
does not edit `M4InputAdapter`, does not add looming semantics, and does not
unfreeze M6/M7 fake behavior. Overlay still advances one neural step per display tick.
`force_hike_still_human` and `inh_cut_is_probe_only` are always true. If
`still_anatomy_scale` is true the probe still passes — do not auto-apply live inh cut.

## M54 probe-only GF inhibitory afferent cut

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m54.probe.tm2_min_k` | source count | 140 | M53 isolated minimum | top-140 ranked late pop inh onto 37-set | probe flag omitted | tm2_min_repeats_lc4 |
| `m54.probe.inh_cut_gf_graph` | probe-only graph_override | off for live | GF inhibitory afferents onto GF 6 | `restricting_outgoing_except` | live never restricts | gf_cut_edges_removed |
| `m54.probe.inh_cut_both_graph` | probe-only graph_override | off for live | tm2_min then gf composed | two `restricting_outgoing_except` calls | live never restricts | both_edges_removed_* |

M54 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not retune cap, does not reduce
`rate_current`, does not raise force/torque, does not live lesion inhibitory anatomy,
does not edit `M4InputAdapter`, does not add looming semantics, and does not
unfreeze M6/M7 fake behavior. Overlay still advances one neural step per display tick.
`force_hike_still_human` and `inh_cut_is_probe_only` are always true. If
`still_anatomy_scale` is true the probe still passes — do not auto-apply live inh cut.

## M55 probe-only synapse weight cap hop repeat

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m55.probe.cap15` | synapse_weight_cap | 15 | live replicate | M48/M51 full hop at live cap | live cap unchanged | cap15_replicates_full |
| `m55.probe.cap0` | synapse_weight_cap | 0 (probe-only) | raw CSR weights | uncap excitation 105 without inh cut | live never 0 | uncap_repeats_hop |

M55 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not change live
`synapse_weight_cap`, does not reduce `rate_current`, does not raise force/torque,
does not live lesion inhibitory anatomy, does not edit `M4InputAdapter`, does not
add looming semantics, and does not unfreeze M6/M7 fake behavior. Overlay still
advances one neural step per display tick. `force_hike_still_human`,
`cap_raise_still_human`, and `live_cap_still_15` are always true. If
`uncap_repeats_hop` is true the probe still passes — do not raise live cap.

## M56 closed-loop tracking

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m56.probe.sweep_amplitude` | rad | 1.0 | probe-only | ±0.5 rad azimuth sweep over 128 steps | live unchanged | sweep_l2_is_transient |
| `m56.probe.locomotion_residual` | m | 0.001 | gate | static CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |

M56 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not change live
`synapse_weight_cap`, does not reduce `rate_current`, does not raise force/torque,
does not live lesion inhibitory anatomy, does not edit `M4InputAdapter`, does not
add looming semantics, and does not unfreeze M6/M7 fake behavior. Overlay still
advances one neural step per display tick. `force_hike_still_human`,
`live_anatomy_unchanged`, and `lc4_repeat_not_required` are always true. If
`tracks_moving_stimulus` is false the probe still passes — do not hike force or
live inh cut.

## M57 optomotor tracking

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m57.probe.sweep_amplitude` | rad | 1.0 | probe-only | same as M56 azimuth sweep | live unchanged | sweep_l2_is_transient |
| `m57.probe.locomotion_residual` | m | 0.001 | gate | static CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |
| `m57.probe.motion_enabled` | bool | true | probe-only | restores live M9 motion path M56 omitted | live default true | hse_sign_follows_sweep |

M57 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not change live
`synapse_weight_cap`, does not reduce `rate_current`, does not raise force/torque,
does not live lesion inhibitory anatomy, does not edit `M4InputAdapter`, does not
add looming semantics, and does not unfreeze M6/M7 fake behavior. Each probe step
feeds `setMouseVelocity` from stimulus planar delta/dt (existing M9 contract).
`force_hike_still_human`, `live_anatomy_unchanged`, `lc4_repeat_not_required`,
and `m56_motion_was_off` are always true. If `tracks_moving_stimulus` is false
the probe still passes — do not hike force or live inh cut.

## M58 HSE graded readout

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m58.probe.sweep_amplitude` | rad | 1.0 | probe-only | same as M57 | live unchanged | sweep_l2_is_transient |
| `m58.probe.locomotion_residual` | m | 0.001 | gate | static CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |
| `m58.probe.motion_enabled` | bool | true | probe-only | same M57 M9 motion path | live default true | hse_current_follows_sweep |
| `m58.probe.hse_current_preference` | pA | 10 | gate | preferred sweep HSE max current | threshold unchanged | hse_current_follows_sweep |
| `m58.probe.vm_preference_gap` | mV | 0.5 | gate | mean Vm gap between HSE_L/R | threshold unchanged | hse_vm_follows_sweep |
| `m58.probe.network_spike_current_ceiling` | pA | 1.0 | gate | static spike without injection | threshold unchanged | spike_readout_is_network |

M58 does not rewrite CSR files, does not enlarge live stimulus radius, does not
flip NT signs, does not enable `synaptic_tau`, does not change live
`synapse_weight_cap`, does not reduce `rate_current`, does not raise force/torque,
does not raise `motion_scale` (still 1000), does not live lesion inhibitory
anatomy, does not edit `M4InputAdapter`, does not add looming semantics, and
does not unfreeze M6/M7 fake behavior. Records HSE/VS injected current and
membrane per step; keeps M57 spike totals for comparison.
`motion_scale_hike_still_human`, `force_hike_still_human`, `live_anatomy_unchanged`,
and `lc4_repeat_not_required` are always true. If large HSE current but Vm stays
at rest, probe STOPs — do not raise motion_scale. If `tracks_moving_stimulus` is
false the probe still passes.

## M59 HSE afferent audit

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m59.probe.sweep_amplitude` | rad | 1.0 | probe-only | same as M58/M57 | live unchanged | sweep_l2_is_transient |
| `m59.probe.locomotion_residual` | m | 0.001 | gate | static CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |
| `m59.probe.motion_enabled` | bool | true | probe-only | same M58 M9 motion path | live default true | hse_current_follows_sweep |
| `m59.probe.hse_current_preference` | pA | 10 | gate | preferred sweep HSE max current | threshold unchanged | hse_current_follows_sweep |
| `m59.probe.vm_preference_gap` | mV | 0.5 | gate | mean Vm gap between HSE_L/R | threshold unchanged | hse_vm_follows_sweep |
| `m59.probe.anatomy_scale_threshold` | count | 20 | gate | combined inh sources/edges onto HSE pair | threshold unchanged | still_anatomy_scale |

### M60 HSE deafferent probe (DF-853)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m60.probe.sweep_amplitude` | rad | 1.0 | probe-only | same as M58/M57 | live unchanged | sweep stimulus |
| `m60.probe.locomotion_residual` | m | 0.001 | gate | static CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |
| `m60.probe.motion_enabled` | bool | true | probe-only | same M58 M9 motion path | live default true | I_ext on deaff |
| `m60.probe.hse_current_preference` | pA | 10 | gate | preferred sweep HSE max current | threshold unchanged | sweep maxI |
| `m60.probe.vm_preference_gap` | mV | 0.5 | gate | mean Vm gap between HSE_L/R | threshold unchanged | hse_vm_follows_sweep_deaff |
| `m60.probe.anatomy_scale_threshold` | count | 20 | gate | total incoming edges removed | threshold unchanged | still_anatomy_scale |
| `m60.probe.static_rest_vm_tolerance` | mV | 2.0 | gate | static_deaff meanVm vs rest −65 | threshold unchanged | static_deaff rest |
| `m60.probe.m59_inh_cut_unlocks_hse_vm` | bool | false | reference | M59 fixture boolean for remaining_exc_swamps_hse | M59 measured | remaining_exc_swamps_hse |

### M61 HSE outgoing silence probe (DF-854)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m61.probe.sweep_amplitude` | rad | 1.0 | probe-only | same as M60/M58 | live unchanged | sweep stimulus |
| `m61.probe.locomotion_residual` | m | 0.001 | gate | static CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |
| `m61.probe.pose_epsilon` | m / rad | 1e-6 | gate | M57 pose_sign_follows_sweep threshold | threshold unchanged | pose sign booleans |
| `m61.probe.motion_enabled` | bool | true | probe-only | same M58 M9 motion path | live default true | I_ext on deaff |
| `m61.probe.anatomy_scale_threshold` | count | 20 | gate | deaff incoming edges removed | threshold unchanged | edges_removed_deaff |

M61 does not rewrite CSR files, does not hike force or motion_scale, does not apply live
HSE deafferent or outgoing silence, does not add looming semantics, and does not require
LC4 repeat. `silent_is_probe_only`, `live_deafferent_still_human`,
`human_stop_live_deafferent`, `motion_scale_hike_still_human`, `force_hike_still_human`, and
`live_anatomy_unchanged` are always true.

### M62 miss locked column probe (DF-855)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m62.probe.miss_base_offset` | rad | 0.8 | probe-only | azimuth offset outside locked FOV | live unchanged | misses_locked_column |
| `m62.probe.miss_sweep_amplitude` | rad | 0.4 | probe-only | sweep± miss azimuth range | live unchanged | sweep delta ≥ 0.3 |
| `m62.probe.min_offset_from_locked` | rad | 0.5 | gate | min \|az−locked\| over miss steps | threshold unchanged | protocol validity |
| `m62.probe.locomotion_residual` | m | 0.001 | gate | static_miss CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |
| `m62.probe.pose_epsilon` | m / rad | 1e-6 | gate | M57 pose_sign threshold | threshold unchanged | pose sign booleans |
| `m62.probe.motion_enabled` | bool | true | probe-only | same M58 M9 motion path | live default true | live intact graph |

M62 does not rewrite CSR files, does not hike force or motion_scale, does not apply live
anatomy cut, does not add looming semantics, and does not require LC4 repeat.
`human_stop_live_deafferent`, `force_hike_still_human`, `live_anatomy_unchanged`, and
`lc4_repeat_not_required` are always true. `misses_locked_column==true` is required;
`pose_sign_follows_sweep_miss` may be true or false.

### M63 same-patch opposite-flow probe (DF-856)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m63.probe.patch_center_offset` | rad | 0.8 | probe-only | patch center at locked+0.8 | live unchanged | misses_locked_column |
| `m63.probe.patch_sweep_amplitude` | rad | 0.4 | probe-only | sweep± span [center±0.2] | live unchanged | same interval ±1e-4 |
| `m63.probe.min_offset_from_locked` | rad | 0.5 | gate | min \|az−locked\| over patch steps | threshold unchanged | protocol validity |
| `m63.probe.recruitment_l2_minimum` | count | 8 | gate | min L2 across pos/neg/static | threshold unchanged | recruitment_matched |
| `m63.probe.locomotion_residual` | m | 0.001 | gate | static_patch CNS pose < 1 mm ≠ walking | threshold unchanged | residual_not_locomotion |
| `m63.probe.pose_epsilon` | m / rad | 1e-6 | gate | M57 pose_sign threshold | threshold unchanged | pose sign booleans |
| `m63.probe.motion_enabled` | bool | true | probe-only | same M58 M9 motion path | live default true | live intact graph |

M63 does not rewrite CSR files, does not hike force or motion_scale, does not apply live
anatomy cut, does not add looming semantics, and does not require LC4 repeat.
`same_patch_opposite_flow`, `force_hike_still_human`, `live_anatomy_unchanged`, and
`lc4_repeat_not_required` are always true. `misses_locked_column==true` is required;
`pose_sign_follows_sweep_patch` may be true or false. If `recruitment_matched==false`,
probe still PASS but do not claim tracking.

### M64 HSE downstream audit (DF-857)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m64.probe.vm_preference_gap` | mV | 0.5 | gate | HSE L/R mean Vm gap on sweep± deaff | threshold unchanged | hse_encodes_deaff |
| `m64.probe.top_type_histogram_limit` | count | 12 | probe-only | top target type strings in graph audit | live unchanged | graph audit |
| `m64.probe.downstream_example_limit` | count | 8 | probe-only | max motor/DN sweep examples | live unchanged | downstream_examples |
| `m64.probe.motion_enabled` | bool | true | probe-only | same M58 M9 motion path on deaff graph | live default true | M60 deaff graph |

M64 does not rewrite CSR files, does not hike force or motion_scale, does not apply live
anatomy cut, does not add looming semantics, does not flip NT signs, and does not add M10
motors. `expand_m10_still_human`, `force_hike_still_human`, `live_anatomy_unchanged`, and
`lc4_repeat_not_required` are always true. `human_stop_expand_m10` equals
`m10_missing_optomotor_effectors`. If true, do not auto-expand M10 — human decision.

### M65 HSE downstream silence probe (DF-858)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m65.probe.downstream_example_limit` | count | 8 | probe-only | max hse_drives example cells | live unchanged | hse_drives_examples |
| `m65.probe.motion_enabled` | bool | true | probe-only | same M58 M9 motion path on deaff/silent graphs | live default true | four sweep conditions |

M65 does not rewrite CSR files, does not hike force or motion_scale, does not apply live
anatomy cut, does not add looming semantics, does not flip NT signs, and does not add M10
motors. `expand_m10_still_human`, `force_hike_still_human`, `live_anatomy_unchanged`,
`lc4_repeat_not_required`, and `human_stop_expand_m10` are always true. Probe PASSES for
either `hse_drives_downstream` or `visual_confound_downstream`. Do not auto-expand M10.

### M66 T4/T5 direction-selectivity probe (DF-859)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m66.probe.motion_enabled` | bool | false | probe-only | M9 HSE inject off; lattice vision only | live default true | four patch conditions |
| `m66.probe.patch_center_offset` | rad | 0.8 | probe-only | same as M63 same-patch | live unchanged | misses_locked_column |
| `m66.probe.patch_sweep_amplitude` | rad | 0.4 | probe-only | same as M63 same-patch | live unchanged | sweep interval |

M66 does not rewrite CSR files, does not hike force or motion_scale, does not apply live
anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, and does not add M10 motors. `expand_m10_still_human`,
`force_hike_still_human`, and `live_anatomy_unchanged` are always true. Probe PASSES for
either `t4t5_follows_sweep` true or false; `misses_locked_column` must be true. If
`t4t5_follows_sweep` and not `pose_sign_follows_sweep_patch`, document EMD without pose
coupling — do not auto-map T4/T5 to motors. Do not claim tracking from T4/T5 spikes alone.

### M67 opponent HS population probe (DF-860)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m67.probe.motion_enabled` | bool | false | probe-only | M9 HSE inject off; lattice vision only | live default true | four patch conditions |
| `m67.probe.patch_center_offset` | rad | 0.8 | probe-only | same as M63 same-patch | live unchanged | misses_locked_column |
| `m67.probe.patch_sweep_amplitude` | rad | 0.4 | probe-only | same as M63 same-patch | live unchanged | sweep interval |

M67 does not rewrite CSR files, does not hike force or motion_scale, does not apply live
anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, and does not add M10 motors. `expand_m10_still_human`,
`force_hike_still_human`, and `live_anatomy_unchanged` are always true. Classical EMD
uses `t4_opponent` (subtype pos vs neg cross-preference), not M66 weak pos≠neg totals.
Probe PASSES for either `t4_opponent` true or false; `misses_locked_column` must be true.
Do not auto-map T4 to motors. Do not claim tracking from T4/HS spikes alone.

### M68 wide-field azimuth bar probe (DF-861)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m68.probe.motion_enabled` | bool | false | probe-only | M9 HSE inject off; merged lattice override only | live default true | four bar conditions |
| `m68.probe.bar_center_offset` | rad | 0.8 | probe-only | same neighborhood as M63 same-patch | live unchanged | misses_locked_column |
| `m68.probe.bar_sweep_amplitude` | rad | 0.2 | probe-only | half M63 sweep on bar center | live unchanged | sweep interval |
| `m68.probe.bar_azimuth_offsets` | rad | ±0.2, ±0.1, 0 | probe-only | five-disk azimuth bar | live unchanged | wide-field contrast |
| `m68.probe.bar_disk_count` | count | 5 | probe-only | disks per step | live one disk | probe-only |

M68 does not rewrite CSR files, does not hike force or motion_scale, does not apply
live anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, and does not add M10 motors or live overlay texture.
`texture_still_human`, `live_world_still_one_disk`, `force_hike_still_human`, and
`live_anatomy_unchanged` are always true. Classical EMD uses `t4_opponent`.
`widefield_unlocks_emd` = `t4_opponent` AND NOT M67 reference (`false`).
If `human_stop_live_texture` is true, do not map the five-disk bar into live M8/M49
without human decision. Probe PASSES for either `t4_opponent` true or false;
`misses_locked_column` must be true.

### M69 HS graded membrane bar probe (DF-862)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m69.probe.motion_enabled` | bool | false | probe-only | same as M68; merged lattice override only | live default true | four bar conditions |
| `m69.probe.bar_geometry` | — | M68 clone | probe-only | five-disk bar via sensory_inputs_override | live one disk | misses_locked_column |
| `m69.probe.vm_preference_gap` | mV | 0.5 | gate | HSE_L/R mean Vm gap (M58 rule) | threshold unchanged | hs_vm_follows_bar |
| `m69.probe.hs_spike_noise_ceiling` | spikes | 5 | gate | HS population spike total per sweep | n/a | hs_spike_readout_is_noise |
| `m69.probe.hse_left_index` | index | 26 | runtime | HSE_L from M67 HS parser | unchanged | hs_vm_follows_bar |
| `m69.probe.hse_right_index` | index | 11 | runtime | HSE_R from M67 HS parser | unchanged | hs_vm_follows_bar |

M69 does not rewrite CSR files, does not hike force or motion_scale, does not apply
live anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, and does not add M10 motors or live overlay texture.
`texture_still_human`, `live_world_still_one_disk`, `force_hike_still_human`,
`live_anatomy_unchanged`, and `human_stop_live_texture` are always true.
Probe PASSES for either `hs_vm_follows_bar` true or false; `misses_locked_column` must be true.
Do not claim tracking from HS Vm or spikes alone.

### M70 T4b outgoing silence bar probe (DF-863)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m70.probe.motion_enabled` | bool | false | probe-only | same as M68; merged lattice override only | live default true | six bar conditions |
| `m70.probe.bar_geometry` | — | M68 clone | probe-only | five-disk bar via sensory_inputs_override | live one disk | misses_locked_column |
| `m70.probe.t4b_audit_count` | count | 1690 | runtime | T4b indices from M66/M67 parser | unchanged | graph silence |
| `m70.probe.t4b_silent_cut` | — | outgoing zero | probe-only | `restricting_outgoing` empty target sets | live anatomy unchanged | silent graph |

M70 does not rewrite CSR files, does not hike force or motion_scale, does not apply
live T4b anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, and does not add M10 motors or live overlay texture.
`texture_still_human`, `live_t4b_lesion_still_human`, `force_hike_still_human`,
`live_anatomy_unchanged`, `human_stop_live_t4b_lesion`, and `silent_is_probe_only` are always true.
Probe PASSES for either `t4b_outgoing_drives_yaw` or `yaw_sign_is_aftershock`;
`misses_locked_column` must be true. Do not claim tracking from T4b spikes or pose sign alone.

### M71 live 2.5D world sampling probe (DF-864)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m71.world_sampling_enabled` | bool | true | live | lattice uses `M71WorldVision` ray hits | old M18 disk when false | parameter_checksum |
| `m71.ground_checker_cell` | m | 0.08 | live | optomotor contrast texture | not a looming variable | sampler |
| `m71.albedo.sky` | — | 1.0 | live | upward / miss rays | engineering | sampler |
| `m71.albedo.wall` | — | 0.25/0.75 checker | live | boundary hits (M76) | engineering | sampler |
| `m71.albedo.stimulus` | — | 0.05 | live | dark sphere | engineering | sampler |
| `m71.albedo.ground` | — | 0.25/0.75 | live | checkerboard | engineering | sampler |
| `m71.probe.motion_enabled` | bool | false | probe-only | activity probe | live default true | four pose conditions |

M71 does not rewrite CSR files, does not hike force/torque/motion_scale, does not apply
live anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, and does not expand M10. `force_hike_still_human`,
`live_anatomy_unchanged`, and `world_sampling_live` are always true.
Probe PASSES when `sky_differs_from_ground` AND `object_left_differs_right`.
Do not claim walking or tracking.

### M72 open-loop world optic flow probe (DF-865)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m72.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw around body | live default 0 | not in parameter_checksum |
| `m72.flow_delta_per_step` | rad/step | 0.02 | probe-only | flow_pos / flow_neg ramp | static offset 0 | four conditions |
| `m72.sky_control_pitch` | rad | 0.5 | probe-only | sky_control body pitch | ground view −0.3 | texture dependence |
| `m72.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m72.probe.motion_enabled` | bool | false | probe-only | no M9 HSE injection | live default true | activity probe |
| `m72.t4_flow_spike_margin` | spikes | 5 | probe-only | t4_follows_flow noise floor | M67 opponent alt | honesty gate |

M72 does not rewrite CSR files, does not hike force/torque/motion_scale, does not apply
live anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, does not write a five-disk bar into live overlay, and does not bump
the M71 snapshot schema. `force_hike_still_human`, `live_anatomy_unchanged`, and
`expand_m10_still_human` are always true.
Probe PASSES when `texture_flow_reaches_eye` is true; `tracks_world_flow` may remain false.

### M73 HS membrane on 2.5D world flow probe (DF-866)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m73.probe.motion_enabled` | bool | false | probe-only | M72 clone; no M9 HSE injection | live default true | four flow conditions |
| `m73.probe.world_sampling_enabled` | bool | true | probe-only | 2.5D checker/walls sampler | live default true | activity probe |
| `m73.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M72) | live default 0 | not in parameter_checksum |
| `m73.flow_delta_per_step` | rad/step | 0.02 | probe-only | flow_pos / flow_neg ramp | static offset 0 | four conditions |
| `m73.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m73.probe.vm_preference_gap` | mV | 0.5 | gate | HSE_L/R mean Vm gap (M58/M69 rule) | threshold unchanged | hs_vm_follows_flow |
| `m73.probe.hs_spike_noise_ceiling` | spikes | 5 | gate | HS population spike total per flow | n/a | hs_spike_readout_is_noise |
| `m73.probe.hse_left_index` | index | 26 | runtime | HSE_L from M67 HS parser | unchanged | hs_vm_follows_flow |
| `m73.probe.hse_right_index` | index | 11 | runtime | HSE_R from M67 HS parser | unchanged | hs_vm_follows_flow |

M73 does not rewrite CSR files, does not hike force/torque/motion_scale, does not apply
live anatomy cut, does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, does not write a five-disk bar into live overlay, and does not bump
the M71 snapshot schema. `force_hike_still_human`, `live_anatomy_unchanged`, and
`expand_m10_still_human` are always true.
Probe PASSES when HS Vm was recorded (`hs_cells` present) and live parameters unchanged;
`tracks_world_flow` may remain false. Do not claim walking from HS Vm or spikes alone.

### M74 slow world flow × synaptic tau compare probe (DF-867)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m74.probe.motion_enabled` | bool | false | probe-only | M72 clone; no M9 HSE injection | live default true | five conditions |
| `m74.probe.world_sampling_enabled` | bool | true | probe-only | 2.5D checker/walls sampler | live default true | activity probe |
| `m74.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M72) | live default 0 | not in parameter_checksum |
| `m74.slow_delta_per_step` | rad/step | 0.0005 | probe-only | slow_pos / slow_neg ramp (~28.6 deg/s) | not 0.02 | slow_flow_used |
| `m74.probe_steps` | steps | 256 | probe-only | per condition | n/a | activity probe |
| `m74.literature_synaptic_tau` | s | 0.005 | probe-only | tau5 conditions (M27) | live tau 0 | tau5_unlocks_* |
| `m74.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m74.probe.t4_slow_spike_margin` | spikes | 5 | gate | weak t4_follows_slow | threshold unchanged | t4_follows_slow_tau* |

M74 does not rewrite CSR files, does not hike force/torque/motion_scale, does not apply
live anatomy cut, does not set live `synaptic_tau` (even if `tau5_unlocks_opponent` or
`tau5_unlocks_pose`), does not add looming semantics, does not flip NT signs, does not call
`setMouseVelocity`, does not write a five-disk bar into live overlay, and does not bump
the M71 snapshot schema. `human_stop_live_tau`, `force_hike_still_human`,
`live_anatomy_unchanged`, and `expand_m10_still_human` are always true.
Probe PASSES when `slow_flow_used` and `live_synaptic_tau_unchanged`; `tracks_world_flow`
may remain false.

### M75 T4 outgoing silence on slow world flow probe (DF-868)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m75.probe.motion_enabled` | bool | false | probe-only | M74 clone; no M9 HSE injection | live default true | six conditions |
| `m75.probe.world_sampling_enabled` | bool | true | probe-only | 2.5D checker/walls sampler | live default true | activity probe |
| `m75.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M74) | live default 0 | not in parameter_checksum |
| `m75.slow_delta_per_step` | rad/step | 0.0005 | probe-only | slow_pos / slow_neg ramp | M74 reuse | slow_flow_used |
| `m75.probe_steps` | steps | 256 | probe-only | per condition | n/a | activity probe |
| `m75.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m75.locomotion_yaw_threshold` | rad | 0.01 | gate | honesty: not walking below this | n/a | yaw_not_locomotion, tracks_world_flow |
| `m75.t4_silent.outgoing_edges_removed` | edges | >0 | probe-only | all T4a/b/c/d outgoing cleared | CSR unchanged | graph gate |

M75 does not rewrite CSR files, does not hike force/torque/motion_scale, does not apply
live T4 outgoing lesion, does not change live `synaptic_tau`, does not add looming semantics,
does not flip NT signs, does not call `setMouseVelocity`, does not write a five-disk bar into
live overlay, and does not bump the M71 snapshot schema. `human_stop_live_t4_lesion`,
`force_hike_still_human`, `live_anatomy_unchanged`, and `expand_m10_still_human` are always
true. Probe PASSES when T4 silent graph built and live parameters unchanged; `tracks_world_flow`
may remain false at 10⁻⁴ rad |Δyaw|.

### M76 wall checker texture (DF-869)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m76.wall_checker_cell` | m | 0.08 | live | same as ground | M71 reuse | sampler |
| `m76.wall_albedo` | — | 0.25/0.75 | live | checker on walls | engineering | equatorial_wall_contrast |
| `m76.probe.motion_enabled` | bool | false | probe-only | M74 clone | live default true | three conditions |
| `m76.probe.world_sampling_enabled` | bool | true | probe-only | 2.5D checker walls sampler | live default true | activity probe |
| `m76.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M74) | live default 0 | not in parameter_checksum |
| `m76.slow_delta_per_step` | rad/step | 0.0005 | probe-only | flow_pos / flow_neg ramp | M74 reuse | slow_flow_used |
| `m76.probe_steps` | steps | 256 | probe-only | per condition | n/a | activity probe |
| `m76.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m76.locomotion_yaw_threshold` | rad | 0.01 | gate | honesty: not walking below this | M75 reuse | yaw_not_locomotion, tracks_world_flow |
| `m76.snapshot.schema` | enum | `digital-fly.m76.snapshot.v1` | live | wall texture bump | old M71 fail closed | snapshot load |
| `m76.model_version` | enum | `digital-fly.m76.wall-texture.v1` | live | wall texture bump | old M71 fail closed | snapshot load |

M76 bumps snapshot to `digital-fly.m76.*`. Does not rewrite CSR, does not hike
force/torque/motion_scale, does not live-cut anatomy, does not expand M10, does
not change live `synaptic_tau`. Probe PASSES when `equatorial_wall_contrast` and
live force/tau unchanged; `tracks_world_flow` may remain false.

### M77 luminance high-pass encoding (DF-870)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m77.luminance_highpass_enabled` | bool | false | probe-only | ON/OFF transient R/L2 | live DC encoding | live_highpass_unchanged |
| `m77.probe.motion_enabled` | bool | false | probe-only | M74 clone | live default true | four conditions |
| `m77.probe.world_sampling_enabled` | bool | true | probe-only | M76 checker walls | live default true | activity probe |
| `m77.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M74) | live default 0 | not in parameter_checksum |
| `m77.slow_delta_per_step` | rad/step | 0.0005 | probe-only | hp_pos / hp_neg ramp | M74 reuse | slow_flow_used |
| `m77.probe_steps` | steps | 256 | probe-only | per condition | n/a | activity probe |
| `m77.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m77.locomotion_yaw_threshold` | rad | 0.01 | gate | honesty: not walking below this | M75 reuse | yaw_not_locomotion, tracks_world_flow |
| `m77.first_sample_prev` | — | current lum | probe-only | no onset flash on step 0 | n/a | self-check |
| `m77.snapshot.schema` | enum | `digital-fly.m76.snapshot.v1` | live | no bump from M76 | old M71 fail closed | snapshot load |

M77 does not bump snapshot. `luminance_highpass_enabled` enters `parameter_checksum`
only when true (live false omits key → m76 checksum unchanged). Does not rewrite
CSR, does not hike force/torque/motion_scale, does not live-cut anatomy, does not
expand M10, does not change live `synaptic_tau`. `human_stop_live_highpass` is
always true. Probe PASSES when DC and HP conditions both ran and live highpass
remains false; do not fail to force opponent or enable live highpass.

### M78 L1 ON bright encoding (DF-871)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m78.l1_on_enabled` | bool | false | probe-only | L1 ON when lum≥0.5 | live never injects L1 | live_l1_on_unchanged |
| `m78.probe.motion_enabled` | bool | false | probe-only | M74 clone | live default true | four conditions |
| `m78.probe.world_sampling_enabled` | bool | true | probe-only | M76 checker walls | live default true | activity probe |
| `m78.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M74) | live default 0 | not in parameter_checksum |
| `m78.slow_delta_per_step` | rad/step | 0.0005 | probe-only | l1_pos / l1_neg ramp | M74 reuse | slow_flow_used |
| `m78.probe_steps` | steps | 256 | probe-only | per condition | n/a | activity probe |
| `m78.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m78.locomotion_yaw_threshold` | rad | 0.01 | gate | honesty: not walking below this | M75 reuse | yaw_not_locomotion, tracks_world_flow |
| `m78.snapshot.schema` | enum | `digital-fly.m76.snapshot.v1` | live | no bump from M76 | old M71 fail closed | snapshot load |

M78 does not bump snapshot. `l1_on_enabled` enters `parameter_checksum`
only when true (live false omits key → m76 checksum unchanged). Does not rewrite
CSR, does not hike force/torque/motion_scale, does not live-cut anatomy, does not
expand M10, does not change live `synaptic_tau`. `human_stop_live_l1_on` is
always true. Probe PASSES when four conditions ran and live l1_on remains false;
do not fail to force opponent or enable live l1_on.

### M79 DN flow audit (DF-872)

| key | unit | value | scope | meaning | live | gate |
|---|---|---:|---|---|---|---|
| `m79.probe.motion_enabled` | bool | false | probe-only | M74 clone | live default true | flow_pos/flow_neg |
| `m79.probe.world_sampling_enabled` | bool | true | probe-only | M76 checker walls | live default true | activity probe |
| `m79.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M74) | live default 0 | not in parameter_checksum |
| `m79.slow_delta_per_step` | rad/step | 0.0005 | probe-only | flow_pos / flow_neg ramp | M74 reuse | slow_flow_used |
| `m79.probe_steps` | steps | 256 | probe-only | per condition | n/a | activity probe |
| `m79.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m79.dn_sign_gap_threshold` | spikes | 5 | gate | \|gap\| for sign / weak follow | n/a | dn_sign_count, any_dn_follows_flow |
| `m79.top_dn_limit` | count | 20 | report | top by \|gap\| only | n/a | fixture size cap |
| `m79.snapshot.schema` | enum | `digital-fly.m76.snapshot.v1` | live | no bump from M76 | old M71 fail closed | snapshot load |

M79 does not bump snapshot. Reuses `M64Runner.matches_dn` for DN census; does not
rewrite CSR, does not hike force/torque/motion_scale, does not live-cut anatomy,
does not expand M10 (`human_stop_expand_m10` always true). Probe PASSES when
`dn_count > 0` and both flow conditions ran; do not wire DNs into M10 from probe
results alone.

M59 does not rewrite CSR files, does not hike force or motion_scale, does not apply
live inhibitory anatomy cut, does not add looming semantics, and does not require
LC4 repeat. `inh_cut_is_probe_only`, `live_inh_cut_still_human`,
`motion_scale_hike_still_human`, `force_hike_still_human`, and
`live_anatomy_unchanged` are always true. If `human_stop_live_inh_cut` is true, do
not write probe inh cut into M8 live anatomy.

## M80 live-input deconfound (DF-873)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m80.probe.motion_enabled` | bool | false / true | probe-only | off vs on contrast, on adds constant (0.5,0) velocity | live default true | static_off vs static_on HSE |
| `m80.probe.motion_velocity_x` | norm. units/s | 0.5 | probe-only | isolates HSE injection from world rotation | velocity zero control | 0 / 0.5 |
| `m80.probe.world_sampling_enabled` | bool | true | probe-only | M76 checker walls both arms | live default true | activity probe |
| `m80.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M74) | live default 0 | not in parameter_checksum |
| `m80.slow_delta_per_step` | rad/step | 0.0005 | probe-only | static / flow_pos / flow_neg ramp | M74 reuse | slow_flow_used |
| `m80.probe_steps` | steps | 256 | probe-only | per condition, six conditions | n/a | activity probe |
| `m80.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m80.locomotion_yaw_threshold` | rad | 0.01 | gate | honesty: not walking below this | M75 reuse | yaw_not_locomotion, tracks_world_flow |
| `m80.live.motion_enabled` | bool | false | live D1 decision | HSE/VS mouse-velocity injection off; world sampling is the only visual drive | re-enable needs human D1 | hse_confound, motion_without_world_change |
| `m80.snapshot.schema` | enum | `digital-fly.m80.snapshot.v1` | live | D1 bump from M76 | old M76 fail closed | snapshot load |
| `m80.model.version` | enum | `digital-fly.m80.deconfound.v1` | live | D1 bump from M76 wall-texture | old M76 fail closed | snapshot load |

M80 bumps snapshot on D1 (human approved 2026-09-18). Live `motion_enabled=false`;
`human_stop_live_motion_off` is always true (re-enabling needs a new human decision).
`live_motion_enabled` in the fixture records the live default (false after D1).
Does not rewrite CSR, does not hike force/torque/motion_scale, does not live-cut
anatomy, does not expand M10, does not change live `synaptic_tau`. Probe PASSES
when `motion_off_still_drives_eye` and all six conditions ran; `hse_confound=true`
was the evidence for D1, not a failure.

## M81 EMD temporal-frequency diagnostic (DF-874)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m81.probe.motion_enabled` | bool | false | probe-only | D1 live (motion off) | live default false | activity probe |
| `m81.probe.world_sampling_enabled` | bool | true | probe-only | M76 checker walls | live default true | activity probe |
| `m81.visual_yaw_offset` | rad | 0 | probe-only | rotates sampler yaw (M74) | live default 0 | not in parameter_checksum |
| `m81.slow_delta_per_step` | rad/step | 0.0005 | probe-only | slow arm | M74 reuse | slow_flow_used |
| `m81.med_delta_per_step` | rad/step | 0.002 | probe-only | med arm (~115°/s) | n/a | t4_speed_selective |
| `m81.fast_delta_per_step` | rad/step | 0.005 | probe-only | fast arm (~286°/s, no alias) | n/a | t4_speed_selective |
| `m81.probe_steps` | steps | 256 | probe-only | per condition, seven conditions | n/a | activity probe |
| `m81.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m81.locomotion_yaw_threshold` | rad | 0.01 | gate | honesty: not walking below this | M75 reuse | yaw_not_locomotion, tracks_world_flow |
| `m81.hse_vm_gap_threshold` | mV | 0.5 | gate | mirrored HSE mean-Vm (M58/M69) | n/a | hs_vm_follows_by_speed |
| `m81.snapshot.schema` | enum | `digital-fly.m80.snapshot.v1` | live | no bump from M80 | old M76 fail closed | snapshot load |

M81 does not bump snapshot. No engine change: no delay lines, no tau change,
no graded synapses (documented gap → proposed engine milestone, not a probe flag).
`human_stop_live_physiology` is always true. Probe PASSES when all seven
conditions ran; opponent-at-any-speed true is a discovery for silence-causality
follow-up, never a live write. Flat-absent everywhere closes the wrong-speed
objection.

## M82 candidate DN steering + silence causality (DF-875)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m82.probe.motion_enabled` | bool | false | probe-only | D1 live (motion off) | live default false | activity probe |
| `m82.probe.world_sampling_enabled` | bool | true | probe-only | M76 checker walls | live default true | activity probe |
| `m82.slow_delta_per_step` | rad/step | 0.0005 | probe-only | slow arm | M74 reuse | candidate selection |
| `m82.fast_delta_per_step` | rad/step | 0.005 | probe-only | fast arm (M81 weak-opponent speed) | M81 reuse | silence_kills_sign |
| `m82.probe_steps` | steps | 256 | probe-only | per condition, eight conditions | n/a | activity probe |
| `m82.behind_stimulus_y` | m | −0.35 | probe-only | park blob behind fly | mouse-mapped live | not flow source |
| `m82.candidate_limit` | count | 8 | probe-only cap | top by \|slow gap\|, \|gap\|≥5 | n/a | candidate_selection_ok |
| `m82.steering_margin` | spikes | 8 | gate | differential proxy flip threshold | n/a | dn_sign_flips_both_ways |
| `m82.dn_sign_gap_threshold` | spikes | 5 | gate | M79 reuse | n/a | dn_sign_count |
| `m82.dn_silence` | probe-only CSR | nil for live | plant-coupling control | `restricting_outgoing` clears candidate outgoing, in-memory | nil restores full graph | dn_drives_m10 |
| `m82.t4_silence` | probe-only CSR | nil for live | M81 follow-up control | clears all T4 outgoing, M75 pattern | nil restores full graph | silence_kills_sign |
| `m82.locomotion_yaw_threshold` | rad | 0.01 | gate | honesty: not walking below this | M75 reuse | yaw_not_locomotion |
| `m82.snapshot.schema` | enum | `digital-fly.m80.snapshot.v1` | live | no bump from M80 | old M76 fail closed | snapshot load |

M82 does not bump snapshot, does not write `M10Constants`, does not actuate M11
from the mapping (recorded proxy only). `human_stop_expand_m10` is always true.
Probe PASSES when all eight conditions ran and the candidate table is consistent;
any gate outcome is a measurement (flip/drives false → M83B leg plant).

## M83A height-hop on the escape plant (DF-876A, D5-A)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m83a.probe.motion_enabled` | bool | false | probe-only | D1 live (motion off) | live default false | activity probe |
| `m83a.probe.world_sampling_enabled` | bool | true | probe-only | live visual path (M37 placement) | live default true | locked_l2_driven |
| `m83a.probe.proprioception_enabled` | bool | false | probe-only | open-loop attribution (M37 parity) | closed-loop variant future | activity probe |
| `m83a.stimulus.ray_distance` | m | 0.4 | probe-only | locked-ray disk (M37 reuse) | n/a | loom_drives_locked |
| `m83a.stimulus.radius` | m | 0.04 | probe-only | live disk | n/a | locked_l2_current |
| `m83a.probe_steps` | steps | 128 | probe-only | 4× M37 integration | n/a | height_hop_magnitude |
| `m83a.motor_channel_lesion` | probe-only bool flags | all true for live | lesion gates M10/M11 actuation only (M38 pattern) | spikes still counted | live never lesions | dlm_necessary, dvm_opposes |
| `m83a.locomotion_residual_threshold` | world units | 0.001 | gate | M37 reuse | report-only | yaw_not_locomotion |
| `m83a.snapshot.schema` | enum | `digital-fly.m80.snapshot.v1` | live | no bump from M80 | old M76 fail closed | snapshot load |

M83A does not bump snapshot and deliberately does NOT rescale mass/thrust:
without muscle force-per-spike data every gate is comparative and therefore
scale-invariant; rescaling cannot fix a failed differential (`human_stop_live_rescale`
always true; scale work belongs to M83B). P1 is封存 on M37 one-shot hop plus M83A
height directionality/lesion; residual scale is recorded, not hidden.

## M83B phase-1 DN mining (DF-876B)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m83b.probe.motion_enabled` | bool | false | probe-only | D1 live (motion off) | live default false | activity probe |
| `m83b.probe.world_sampling_enabled` | bool | true | probe-only | M76 checker walls | live default true | activity probe |
| `m83b.slow_delta_per_step` | rad/step | 0.0005 | probe-only | slow arm | M74 reuse | gap tables |
| `m83b.fast_delta_per_step` | rad/step | 0.005 | probe-only | fast arm (M81 weak-opponent speed) | M81 reuse | gap tables |
| `m83b.probe_steps` | steps | 256 | probe-only | per condition, four conditions | n/a | activity probe |
| `m83b.mining_gap_threshold` | spikes | 5 | gate/store | M79 reuse; only qualifying DNs stored | n/a | mined_entry_count |
| `m83b.snapshot.schema` | enum | `digital-fly.m80.snapshot.v1` | live | no bump from M80 | old M76 fail closed | snapshot load |

M83B phase 1 stores no wiring, mapping, or body change (`human_stop_wire_legs`
always true). 1358 DNs scanned, 536 stored, 31 opponent pairs mined;
shortlist recommendation (DN1a slow) is documentation, not a live readout.

## M83B phase-2 leg mapping (DF-876B)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m83b.leg.pair` | runtime indices | 2779 / 4287 (DN1a L/R) | probe-only selection | strongest slow opponent, R triply replicated; slow-specific | human wire decision | turn_flips |
| `m83b.leg.drive_gain` | N/spike-mean | 10 | engineering approximation | borrows M10 force units for B-3 sweep | probe-only record | 5 / 10 / 20 |
| `m83b.leg.turn_gain` | N·m/spike-mean | 0.5 | engineering approximation | borrows M10 torque units for B-3 sweep | probe-only record | 0.25 / 0.5 / 1 |
| `m83b.leg.flip_margin` | spikes | 5 | gate | consistent with dn_sign_gap_threshold | n/a | turn_flips |
| `m83b.leg.silence` | probe-only CSR | nil for live | coupling control | clears DN1a outgoing (M75 pattern), in-memory | nil restores full graph | leg_silence_changes_motors |

Phase 2 records forces only (`drive_force`/`turn_torque` as run means);
nothing actuates M11 and nothing enters live (`human_stop_wire_legs` always
true). turn +10/−22 flips at margin 5; silence preserves spikes and moves
motors. Body integration and gain sweep belong to B-3.

## M83B phase-3 closed-loop walking (DF-876B)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m83b.walk.leg_forward_damping` | 1/s | 2.0 | engineering approximation | probe-only `leg_planar_damping` call arg on `M11Body.integrate`; forward glides | nil restores isotropic live branch | 1 / 2 / 4 |
| `m83b.walk.leg_lateral_damping` | 1/s | 8.0 | engineering approximation | sideways sticks; no joints/gait modeled | nil restores isotropic live branch | 4 / 8 / 16 |
| `m83b.walk.turn_margin` | rad | 0.0005 | gate | 5× above 1e-4 drum noise floor | n/a | turn_follows_proxy_a/b |
| `m83b.walk.lesion_margin` | rad | 0.0005 | gate | same floor | n/a | lesion_matters |
| `m83b.walk.path_threshold` | world units | 0.001 | gate | M37 residual scale | n/a | walks |
| `m83b.walk.steps` | steps | 512 | probe-only | early/late 256 windows for settling | n/a | window comparison |

The damping argument never enters snapshots, checksums, or live defaults
(nil branch is the exact old code). No reverse gear by construction
(drive = L+R ≥ 0; documented limit). Settled pace 0.33–0.57 u/s measured
in the slow-drum regime; never tuned to fit.

## M84 robustness sweep + direction starts + long wall run (DF-877)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m84.sweep.corners` | gain sets | (5,0.25,2,8)/(10,0.5,2,16)/(10,0.5,4,8) | probe-only | drive/turn/fwd-damp/lat-damp corners around the B-3 point | n/a | sweep_fidelity_corners |
| `m84.direction_starts` | rad | 0.9/−0.9/1.8 | probe-only | fresh views hunting the missing + turn | n/a | plus_turn_seen |
| `m84.long_steps` | steps | 2048 | probe-only | 4× walk length for wall behavior | n/a | wall_stuck, long_sustained_ratio |
| `m84.snapshot.schema` | enum | `digital-fly.m80.snapshot.v1` | live | no bump from M80 | old M76 fail closed | snapshot load |

M84 reuses the parameterized B-3 closed loop (bit-identical defaults,
verified by fixture diff). Fidelity 3/3 (not knife-edge); + turn unseen
in 5 starts (parked stimulus breaks arena symmetry — documented caveat);
long run pins at the wall (sustained 0.16 — genuine gap, no scripted
unstick). No live change of any kind.

## M85 mirror-scenery control (DF-878; plasticity routing deferred to P4)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m85.stimulus.mirror_x` | world units | 0.3 | probe-only | mirror disks at (∓0.3,−0.35) | n/a | scenery_driven |
| `m85.stimulus.speck` | world units | r=0.001 at (0,−5) | probe-only | effectively diskless control | n/a | speck_quiet |
| `m85.mirror_margin` | rad | 0.0005 | gate | same floor as walk turn margin | n/a | scenery_driven, internal_bias |
| `m85.snapshot.schema` | enum | `digital-fly.m80.snapshot.v1` | live | no bump from M80 | old M76 fail closed | snapshot load |

M85 reuses the B-3 closed loop with a `stimulus` override (default =
parked, bit-identical). internal_bias=true: mirror disks turn the same
way and the speck turns hardest — not scenery. Amendment (M90): the
"anatomical" gloss is downgraded — bias is best explained by dataset
left-retina truncation (1112:2265 R1-R6), not organismal asymmetry.
No live change of any kind. (Plasticity routing,
once slated DF-878, deferred to P4 per 2026-09-18 MVP scope decision:
snapshot persistence suffices for MVP individual continuity.)

## M90 eye-mapping forensics (DF-882)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m90.nodes.r1_r6` | bodies | L1112/R2265 | measured annotation | MaleCNS v1.0 body table at minconf 0.5; real eyes symmetric — left retina under-reconstructed in-dataset | n/a (read-only audit) | R/L ratio 2.04 |
| `m90.nodes.lamina` | bodies | L1 884/892, L2 886/893 | measured annotation | balanced <10%: lamina symmetric, defect is photoreceptor-level | n/a | balance gate |
| `m90.lattice.mapped_rate` | fraction | L0.980/R0.951 | measured pipeline | our L1-hex inheritance neutral within 5pp | n/a | neutrality gate |
| `m90.lattice.gaze` | rad elev. mean | L0.80/R0.32 | measured pipeline | downstream of the same gap: R looks equatorial, L dorsal | n/a | documented, not gated live |
| `m90.snapshot.schema` | enum | `digital-fly.m86.snapshot.v1` | live | no bump, no source changes | old m80 fail closed | snapshot load |

No live/source changes (asserted in-script). No gain compensation (makeup,
same family as sign flips and force hikes — forbidden without human
decision, not recommended). Repair ranking: accept+document (recommended) /
connectivity-inferred recovery (own evidence gate required) /
mirror-augment (rejected: fabrication). Any eye repair re-opens DN1a
validation — dependency recorded here.

## M86 live leg wiring (DF-879)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m86.leg.enabled` | bool | true | live human decision | DN1a pair drives beside frozen M10; off reproduces m80 | `leg_enabled=false` | legs_on vs legs_off wander |
| `m86.leg.drive_gain` | N/spike | 10 | engineering approximation | measured B-3 point, not muscle data | probe-only record | 5 / 10 / 20 (M84 corners) |
| `m86.leg.turn_gain` | N·m/spike | 0.5 | engineering approximation | measured B-3 point | probe-only record | 0.25 / 0.5 / 1 (M84 corners) |
| `m86.leg.forward_damping` | 1/s | 2.0 | engineering approximation | probe-only call arg; nil keeps live-old branch | `leg_enabled=false` | 1 / 2 / 4 (M84 corners) |
| `m86.leg.lateral_damping` | 1/s | 8.0 | engineering approximation | sideways sticks; no joints modeled | `leg_enabled=false` | 4 / 8 / 16 (M84 corners) |
| `m86.leg.indices` | runtime indices | 2779 / 4287 | measured pathway mapping | DN1a L/R, outside M10, validated at load | n/a (read-only if disabled) | M86 leg readout |
| `m86.snapshot.schema` | enum | `digital-fly.m86.snapshot.v1` | live | leg wiring bump | old m80 fail closed | snapshot load |
| `m86.model.version` | enum | `digital-fly.m86.leg-wiring.v1` | live | leg wiring bump | old m80 fail closed | snapshot load |

Readout is non-consuming (verified in both engines); M10 six-cell contract
untouched. Differential-pair audit replaces one-hot for bilateral legs.
Rightward bias and wall-stick ship as documented traits.

## M103 live DNp73 leg wiring (DF-897, user-approved)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m103.dnp73_leg.enabled` | bool | true | live human decision | DNp73 pair drives beside DN1a/M10; off isolates DN1a | `dnp73_leg_enabled=false` | wall_on vs wall_dn1a_only |
| `m103.dnp73_leg.gains` | shared | 10 / 0.5 | engineering approximation | borrows M86 DN1a gains (B-2/B-3 point, not muscle data); no DNp73 sweep exists | `dnp73_leg_enabled=false` | pending DNp73 gain sweep (M104+) |
| `m103.dnp73.indices` | runtime indices | 410 / 327 | measured pathway mapping | DN1pB L/R instances, outside M10/DN1a, validated at load | n/a (read-only if disabled) | M103 pair audit |
| `m103.snapshot.schema` | enum | `digital-fly.m103.snapshot.v1` | live | DNp73 wiring bump | old m86 fail closed | snapshot load |
| `m103.model.version` | enum | `digital-fly.m103.leg-wiring.v1` | live | DNp73 wiring bump | old m86 fail closed | snapshot load |

Readout is non-consuming; M10 six-cell contract untouched. M86 probe pins
the new flag off so its legacy fixture regenerates bit-identically.

## M87 wall-feel (DF-880)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m87.wall.touch_definition` | normal components | \|nx\|+\|ny\|>0.5 | engineering rule | ground-only contact is exactly (0,0,1) and never counts; fixed a ground/wall metric confusion inside this milestone | n/a | wall_fraction recompute |
| `m87.wall_run.start` | world units/rad | (0,0.5) yaw π/2 | probe-only | guaranteed wall episode | n/a | wall_reached |
| `m87.probe_steps` | steps | 1024 | probe-only | 8×128 windows for contact episodes | n/a | unstick_seen |
| `m87.contact_response` | 3-way bool | more/less/same | gate | exactly one true; 2× magnitude rule | n/a | turns_*_in_contact |
| `m87.snapshot.schema` | enum | `digital-fly.m86.snapshot.v1` | live | no bump from M86 | old m80 fail closed | snapshot load |

Measured: wall reached and pinned; turn magnitude unchanged in contact
(same=true); no unstick; yaw continues while pinned. Touch→turn wiring
absent — shipped trait, no scripted unstick. No live change of any kind.

## ## M88 graded lamina (DF-884)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m88.graded.set` | probe-only index set | R/L1/L2 lattice (4837 cells) | engineering isolation | non-spiking insect photoreceptor/LMC physiology (textbook, not fitted) | nil/empty restores all-spiking | front_end_silent |
| `m88.graded.release_gain` | 1 | 1.0 | engineering approximation | spike-equivalent at threshold; proportional below | probe-only record | fixed at 1.0 for M88a |
| `m88.probe.*` | — | M81 drum reuse | measured probe protocol | static/slow/med/fast ±, 256 steps, motion off, tau 0 | probe flag omitted | opponent/VM gates |
| `m88.snapshot.schema` | enum | `digital-fly.m86.snapshot.v1` | live | no bump, no live graded write | old m80 fail closed | snapshot load |

Graded membership is config-side (like source_signs/graph_override), never
in snapshots or checksums; live stays all-spiking (`human_stop_live_physiology`
always true). Measured (legs-off pin): parity holds, front end silent,
operating point sane; strict opponent true at slow+med only on noise-scale
margins (T4c −2, T4b −15) — same weak-gate class as M66/M68, not an EMD claim.
Graded drive *shrinks* T4 direction gaps vs spiking (slow 42–77 → 2–9):
tonic release saturates both directions. Missing piece isolated harder to
differential delay.

Probe isolation rule (generalized D1 lesson, enforced after an M80 `live_like`
bypass was caught by fixture diff): every probe base config must explicitly
pin every live dynamic default (`motion_enabled`, `leg_enabled`, …).
M80's bit-identical 769-regeneration under pins+graded-engine proves the
mechanism: pinned-off ⟺ pre-change dynamics exactly (readout non-consuming,
nil-damping branch exact, graded-off kernels exact).

## M91 source-type delay lines (DF-885)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m91.delay.taps` | steps | 0..<64 per node | probe-only mechanism | ring buffer of spike trains; tap 0 is exactly the old path | empty map restores old path | parity + arrival timing |
| `m91.delay.sets` | cell types | Mi1/Tm3/union | measured census | Mi1 1773, Tm3 2054 exact type match in MaleCNS | nil restores full graph | per-arm opponent |
| `m91.delay.values` | ms | 10, 30 | probe-only sweep | brackets the literature delay guess; not fitted | n/a | per-arm opponent |
| `m91.snapshot.schema` | enum | `digital-fly.m86.snapshot.v1` | live | no bump, no live delay write | old m80 fail closed | snapshot load |

History is probe-config state, never snapshotted (empty-set restore is
exact on all tested paths). Parity net caught a Metal graded-term drop
and a brace-nesting slip during construction; both fixed and smoke-kept.

## M89 MVP audit (DF-881)

| Parameter | Unit | Default | Evidence status | Source / rationale | Disable switch | Sensitivity test entry |
|---|---:|---|---|---|---|---|
| `m89.universe.mm_per_unit` | mm/unit | 40 | universe-design anchor | body disk Ø0.06u ↔ 2.5mm body length; order-of-magnitude comparison only, NOT dynamics calibration | n/a | speed band fraction |
| `m89.reference.saccade_threshold` | deg/s | 200 | literature | Geurten et al. 2014 walking saccade criterion | n/a | saccade_absent |
| `m89.reference.walk_band` | mm/s | 6–14 | literature | Han et al. 2021 Buridan speeds cluster | n/a | in_band fraction |
| `m89.audit.fixtures` | count | 152 | measured inventory | every fixture JSON under docs/fixtures | missing file fails | STOP sweep |
| `m89.snapshot.schema` | enum | `digital-fly.m86.snapshot.v1` | live | no bump from M86 | old m80 fail closed | snapshot load |

No full-graph run, no live change, no new physiology. Verdict: §20 passes
with two recorded deviations (no experience-dependent change per user
scope decision; no +turn/wall-escape). Distributions: speeds same order,
hotter tail; saccades/bouts absent; R-bias 16/16. Also fixes a latent
m12-check.sh bug (`M8*` glob collides with M80+ milestone files).
