# M90 eye-mapping forensics (DF-882)

Question: the closed-loop animal turns right 16/16 with R DNs firing
2.25× L overall. M85 called this "anatomical". But real fly eyes are
bilaterally symmetric (~1–2% fluctuating asymmetry) — is the bias fly
biology, or did we build a crooked eye?

## Measured (all recomputed in `scripts/m90-check.sh`)

| Level | L | R | Verdict |
|-------|---|---|---------|
| nodes.jsonl R1-R6 (runtime input) | 1112 | 2265 | **1:2.04 in the source data** |
| nodes.jsonl L1 | 884 | 892 | balanced (<10%) |
| nodes.jsonl L2 | 886 | 893 | balanced (<10%) |
| lattice mapped (inheritance) | 1090 (98.0%) | 2155 (95.2%) | side-neutral (<5pp gap) |
| lattice gaze elevation mean | 0.80 | 0.32 | R looks equatorial, L looks dorsal |
| real fly eye | ~4500 R1-R6 | ~4500 R1-R6 | symmetric by development |

Root-cause chain (one-time feather audit with stock pyarrow, command
recorded below; repeatable gates above use runtime files only):

- Raw MaleCNS annotations contain exactly 3377 R1-R6 (1112 L / 2265 R),
  all `ol_sensory`, none filtered as glia. Our node filter dropped zero
  of them; our L1-hex inheritance maps 96% on both sides.
- So the left retina is **under-reconstructed in MaleCNS v1.0 itself**:
  ~1100 of ~4500 left R1-R6 traced vs ~2265 right. (Which EM-volume or
  tracing-priority choice caused it is a dataset question, out of scope.)
- The gaze-elevation split is downstream of the same gap: whichever left
  hexes survived point dorsal on average.

Feather audit command (needs pyarrow, one-time; not part of the repeat
check): count `type=='R1-R6'` by `rootSide||somaSide` in
`data/raw/body-annotations-male-cns-v1.0-minconf-0.5.feather`.

## Verdict

1. **Not our pipeline's bug** (filter clean, inheritance neutral, lamina
   balanced) **and not fly biology either** (real eyes symmetric). It is
   dataset truncation, inherited honestly by our build.
2. M85's `internal_bias=true` stands as *model-internal*, but its gloss
   ("anatomical handedness") is **downgraded**: the bias is best explained
   by a half-missing left eye, not by organismal asymmetry. Amended in
   M85/M86/M89 docs (see below).
3. **No gain compensation.** Scaling left-eye drive ×2 would be makeup —
   same family as NT sign flips and force hikes. Forbidden without a
   human decision, and not recommended.
4. Repair options, ranked (all human-gated, none automatic):
   - (a) Accept + document (recommended): our individual happens to have
     an underdeveloped left eye — biologically precedented as a defect
     phenotype — and behaves accordingly. R-bias keeps its traceable cause.
   - (b) Recover missing cells: only via connectivity-inferred anatomy
     (no annotated bodies exist to map) — inventing sensory channels,
     requires its own evidence gate; not recommended now.
   - (c) Mirror-augment the left eye from the right: fabrication with a
     symmetry prior; breaks every "measured annotation" claim downstream.
     Rejected, recorded so nobody re-proposes it quietly.
5. Standing consequence: DN direction signals (incl. the DN1a pair) were
   measured through this asymmetric eye. Within-cell pos/neg gaps do not
   depend on eye size in principle, but operating points do. **Any eye
   repair re-opens DN1a validation** — recorded here so the dependency is
   explicit.

No live/source changes by this milestone (check asserts m86 live state).
No XCTest: forensic data milestone, no new runtime code; validation is
`scripts/m90-check.sh` itself, in the `check.sh` chain.

## 附：现有缺失下目标可行性（2026-09-18 用户问题）

21 个有 DN1a 读数的条件（全 fixture 普查）：左赢 2 次
（`slow_pos_leg` 41/29、`slow_pos_legsilent` 39/32，开环 imposed +flow），
闭环 0 次；总量 L=1052/R=2193。

- 脑做决定：可行，不受缺细胞影响（lesion 双向敏感、确定性逐位复现、闭环回流）。
- 自然选择：部分可行。右转/前进/跳蹲有（脑控实锤）；左转 21 中 2 且全在开环，
  闭环结构性缺席——缺细胞是主因之一；在现有数据下左转选择不可达。
- 暂停/倒挡（植物未接线）、扫视节律（引擎无延迟比较）与眼睛无关。
- 结论：缺失挡住的是"左"，没挡住"决定"；修眼睛≠变自然，不修≠不能脑控。
  路线不变（M88 引擎＋倒挡/刹车＋触觉→转向优先），修眼则重测 DN1a。

## CLI

```bash
zsh scripts/m90-check.sh
```

See also [M18 photoreceptor lattice](m18-photoreceptor-lattice.md),
[M85 mirror scenery](m85-mirror-scenery.md) (amended),
[M86 live legs](m86-live-legs.md) (amended),
[M89 MVP audit](m89-mvp-audit.md) (amended).
