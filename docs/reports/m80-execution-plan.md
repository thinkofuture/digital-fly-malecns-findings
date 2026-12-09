# M80 执行重置计划：P1 封存 + P2 重开（DF-873 起）

日期：2026-09-18
快照 / 模型：`digital-fly.m80.snapshot.v1` / `digital-fly.m80.deconfound.v1`（D1 已 bump，旧 m76 拒载）
状态：`GOAL BLOCKED（M78 之后）` 的出路文档，不是新感官补丁。
前置阅读：[北极星](../Digital_Fly_Project_Core_v0.2.md) §6/§13/§14，
[M76 围墙纹理](m76-wall-texture.md)，[M79 DN 审计](m79-dn-flow-audit.md)，
`DEVELOPMENT_TODO.md` “M49 之后 / GOAL BLOCKED”。

> 一句话：价值观没偏，技术栈偏了。拿逃逸回路 + 飞行功率肌 + 瞬时点神经元 +
> 质点身体，去解持续行走 / optomotor 转向，注定在 1e-4 rad 打转。
> 本计划冻结感官纹理线，封存 P1，重开 P2。

---

## 1. 第一性原理标准（判偏依据）

| # | 北极星 | Phase 含义 |
|---|---|---|
| 1 | 因果连续 | 可见运动必须来自 `感觉→MaleCNS→电机→力→姿态→新感觉`，不许 `escape()/flyTo()` 截断 |
| 2 | 个体连续 | 昨天真状态改变今天。P4 可塑性明确延后，本计划不扣分、不冒充 |
| 3 | 有机体无语义变量 | hunger/fear/目标只许观察层推断，不许反向控制 |
| P1 | 黑点闭环 | 任一真通路动一下 + lesion 对照 + 可追溯，即算成 |
| P2 | 地面身体 | 腿/接触/行走/转向，`rest≠freeze`，轨迹来自 actuator dynamics |
| P3 | 连续飞行 | 每帧 motor + 视觉控制，无预选终点 |

## 2. 方向 verdict：德没偏，型偏了三处

**没偏（保留）：** M0–M7 冻结不解冻；证据门控 + STOP live lesion/hike；
M74 `tracks_world_flow=true` 误报主动纠正；aftershock≠走路；M71 纠正“单盘≠世界”。
这些是项目下限，不动。

**偏了三处（load-bearing，必须改）：**

### 偏 1 — M10 选错肌肉：用起飞肌做行走题

`Sources/DigitalFlyApp/M10Actuation.swift:12-65` 现 live 六路：
TTMn L/R、DLM、DVM、b1 L/R。前四是跳跃逃逸 / 间接飞行功率肌，
生物学输出是一次性大功率跳 / 扑翼，不是腿式持续差速力。
只有 b1 管 yaw，且 M75/M76 实测 256 step 里 b1 仅 0–9 spikes。

证据：

* `docs/fixtures/m79/activity-report.json`：1358 DN，337 弱方向差（`|gap|≥5`），
  前 20（DNp66/DNb05/DNp42…）**无一在 M10 内**，`top_dn_m10_motor_count=0`。
* `m38`：`cancellation_dominates=false`，`ttmn_left_only` plane 0.18mm（<1mm）；
  `long_full` 1.2mm 是 70 motors 时长累积，非 live 32-step 行为。
* `m39/m40`：LC4/GF 仅 w0 各 1 spike，w1–w3 58 motors 零 LC4/GF；
  `chain` 隔离 LC4→GF→TTMn_left 后仍 47 late motors，`bypass_locked=true`。

结论：P1 逃逸执行器解 P2 行走任务，类别错误。再调感官也过不了验收。

### 偏 2 — 神经模型算不出运动：接线对，计算没了

T4 对手 EMD = 延迟-比较-相减，需要分级电位 + 突触延迟 + 时间低通 + ON/OFF 分离。
现 live：`synaptic_tau=0`（`NeuralEngine.swift:44-46`，本步丢弃）、delay 恒 0、
无 Mi1/Tm3 延迟线，R/L1/L2 全是 spike 率替代（`M71WorldVision.swift:268-289`）。

smoking gun：

* `m78`：L1 ON 把 L1 从 ~300 拉到 ~20000，T4 总数几乎不变，无对手。
* `m77`：高通一开正转 T4/电机全 0。
* `m69/m73`：8 HS 全同向去极化；`m70/m75` 切掉全部 T4b（11 万边）/
  全部 T4（48 万边）后 yaw 符号还在，`yaw_sign_is_aftershock=true`。

在没有延迟器的电路上调亮度，M71–M79 已证穷尽。`GOAL BLOCKED` 正确。

### 偏 3 — 身体不是 P2 身体 + 时间基断了 + live 混叠

* `M11Body.swift`：质点 + 高度 + yaw + pitch + 罚接触，无腿、无摩擦各向异性、
  无翼气动。DN 差分再对也表达不出转向。
* `mass=1kg`（真蝇 ~1mg）、`forceGain=10` 无标定，mm/1e-4 rad 无生物尺度。
* 全图一步 0.05–0.06s，live 每显示 tick 至多 1 步，1kHz 名义时间被拉慢 ~50 倍。
  Optomotor 要 10–30ms 延迟，时间基碎了 EMD 更不可能。
* Live 双输入混叠：`M8Configuration.motion_enabled=true` 的鼠标速度→HSE/VS
  注入（`M9Sensory.swift:226-243`）与世界采样同时开。M58–M60 已证
  HSE 被网络淹没（`current_without_vm=true`）。世界采样上线后该注入应关。

---

## 3. 总路线：封 P1，开 P2，冻纹理，补计算，换身体

| 线 | 处置 | 说明 |
|---|---|---|
| 感官纹理线 M71–M79 | **冻结** | 不再开亮度/纹理/高通/L1 变体 |
| P1 looming hop | **封存为 Done** | one-shot hop + zero-motor 对照 + lesion，已满足黑点闭环 |
| P2 行走/转向 | **重开** | 新执行器 + 新身体 + 延迟计算，三者缺一不测闭环 |
| live 增益/解剖 | **继续 STOP** | force/torque、NT 反号、live lesion、高通/L1 ON 全部保持 STOP |
| M6/M7 | **继续冻结** | 不解冻补假行为 |

**不再做清单（写死，后续探针复述）：**
不 hike force/torque/motion_scale；不 live 切抑制/去传入/T4/T4b/GF；
不改 NT 符号/换算/cap（cap=15 保持）；不写 live 高通/L1 ON/条带纹理；
不把 1e-4 rad / mm aftershock 写成行走；live tau 保持 0 直到 M81 出门。

---

## 4. 里程碑总览（M80–M85）

| 里程碑 | DF | 性质 | 人拍板点 |
|---|---|---|---|
| M80 解混 + 验收拆分 | DF-873 | live 小手术 + 文档（已做 2026-09-18，D1 已决：motion off，快照 m80） | 是否关 `motion_enabled`、是否 bump m80 快照、是否承认 P1 Done |
| M81 最小延迟-比较生理 | DF-874 | probe-only（已做 2026-09-18：三速全无稳健对手，fast 弱门待 silence 对照） | 延迟/tau/分级任一写 live 都要人批；默认不写 |
| M82 DN 转向 probe 映射 + 沉默因果 | DF-875 | probe-only（已做 2026-09-18：无差速、无 wire-up，判 M83B） | 是否扩展 M10（候选名单制，非自动→已否决） |
| M83 身体二选一 | DF-876A/B | A（已做：高度跳+lesion 全过，P1 封存，单柱降级） / B（已做：31 对手对挖掘＋DN1a 映射＋闭环行走，方向保真+剪线有效，live 未动） | 选 A 高度跳（快）还是 B 腿式差速（真 P2） |
| M84 新植物闭环跟踪 | DF-877 | probe-only（已做 2026-09-18：保真 3/3，左转仍缺，卡墙真缺口，live 未动） | 是否接受新 `tracks_world_flow` 门（未达：无左转闭环，墙会卡） |
| M85 镜像景对照 | DF-878 | probe-only（已做 2026-09-18：internal_bias=true，右偏在脑内，景无辜） | 景/脑二选一（已决：脑内） |
| M86 live 腿接线 | DF-879 | **已做 2026-09-18：DN1a 进 live，快照 m86，漫游/跟随/对照全过，右偏+卡墙出厂** | 人已拍板；增益/新线/解卡全部继续 STOP |
| M87 卡墙实测 | DF-880 | probe-only（已做 2026-09-18：same=true、无 unstick、被钉照转，触觉→转向缺席） | 任一成立都是测量；禁脚本解卡 |
| M89 MVP 审计 | DF-881 | 无全图（已做 2026-09-18：§20 通过＋两注记偏差，分布诚实） | 审计只记录、不调参；可塑性延后已由人定 |
| M90 眼睛取证 | DF-882 | 无全图（已做 2026-09-18：左视网膜欠重建在源头，继承中性；禁增益补偿） | 只取证不修图；修眼重开 DN1a 验证 |
| M88 引擎延迟/分级 | DF-884 | 分级 lamina 已做 2026-09-18（parity/静默/工作点全过；对手未解锁，反把方向差抹平；缺口收敛到差分延迟） | 参数化延迟线未开，任何 live 生理写入都要人批 |
| M85 镜像景对照 | DF-878 | probe-only（已做 2026-09-18：internal_bias=true，右偏在脑内，景无辜） | 景/脑二选一，任一成立都是测量成功 |

依赖链：M80 → M81 → M82 → M83 → M84 → M85。M81/M82 可并行跑 probe，
但 M84 必须等 M82+M83 出门。M85 不阻塞 M84。

---

## 5. 各里程碑细则

### 5.1 M80 解混 + 验收拆分（DF-873）

**目标：** 还因果链一个干净输入，还验收一个诚实刻度。

* live 变更（需人批，二选一）：
  * （a）`motion_enabled` live 默认 `true→false`，世界采样成为唯一视觉驱动；
    proprio 保持 on。`parameter_checksum` 变化 → 快照 bump
    `digital-fly.m80.snapshot.v1` / `digital-fly.m80.deconfound.v1`，旧 m76 拒载。
  * （b）保持 live 不动，仅 probe 对比 `motion_on/off`。若选（b），快照不 bump。
  * 推荐（a）。M9 HSE/VS 注入是前世界采样时代的脚手架，留着就是隐藏控制器嫌疑。
* 文档变更：本文件 + `parameter-ledger.md` 追加 M80 行 + TODO 追加
  “P1 Done（hop 封存）/ P2 重开”段。不碰 M6/M7。
* 探针（无论选 a/b 都跑）：M74 慢鼓 `static/flow_pos/flow_neg` ×
  `motion_on/off`，256 step，tau=0，cap=15，force=10。记录 HSE 电流/Vm、
  motors、pose。门：`motion_off_still_drives_eye`（世界采样独立驱动 R/L2）、
  `hse_confound_removed`（关注入后 static HSE spike 下降）。
* STOP：不 hike 任何增益；不碰 NT/tau/cap；不扩展 M10。
* CLI：
  ```bash
  ./DigitalFly --m80-self-check
  ./DigitalFly --m80-activity-probe --runtime-dir data/generated/full \
    --m80-report docs/fixtures/m80/activity-report.json
  ```
* 产物：`docs/m80-deconfound.md`（若 live 改了则含快照说明）+
  `docs/fixtures/m80/activity-report.json`（schema `digital-fly.m80.activity.v1`）。

### 5.2 M81 最小延迟-比较生理（DF-874，已执行，方案有调整）

> 执行调整（2026-09-18）：原三臂中 tau 臂与 M74/M27 重复（全局 tau5 已两次证伪），
> 分级臂在瞬时突触引擎下恒为平庸结论（spike 是唯一载波），延迟线引擎没有且全局
> 延迟无法产生差分延迟。M81 改为零引擎改动的速度诊断（三速鼓测 EMD 时间频率
> 签名），引擎缺口记为拟 M88（M86 腿接线、M87 卡墙已占号）。详见 `docs/m81-delay-compare.md`。

**目标：** 先让电路“能算运动”，再谈看见运动。probe-only，live 一律不动。

* 探针内容（三件套，逐个 ablation）：
  1. 突触延迟：Mi1/Tm3→T4 路径 probe-only delay（文献量级 10–30ms，先单值，不扫谱）；
  2. `synaptic_tau` probe-only 5ms（复用 `M27Constants.literature_synaptic_tau`），
     与 M27 的全网 tau 不同，这次只开视觉前级；
  3. 分级前级：R/L1/L2/Mi probe-only 分级输出（非 spike 率替代的可控对照，
     允许与现有 LIF 并存跑对照，不改 live 引擎默认）。
* 协议：M76 围墙 + M74 慢鼓，`static/flow_pos/flow_neg`，256 step，
  motion off（M80 之后），world_sampling on。读 T4a/b/c/d 对手门（M67 严格门，
  1-spike 不算）、HS Vm（M69 门，0.5mV）、pose 仅记录不判。
* 门：
  * `t4_opponent`（严格）/ `hs_vm_follows_flow` / `delay_unlocks_opponent` /
    `tau_unlocks_opponent` / `graded_unlocks_opponent`；
  * `tracks_world_flow=false` 恒（本里程碑不判走，只判算子）；
  * `human_stop_live_physiology=true` 恒真。
* STOP：任一条件解锁 EMD 也不得自动写 live delay/tau/分级；
  不 hike force；不扩展 M10。
* CLI / 产物：`--m81-self-check`（无全图，delay/tau/分级 smoke +
  live tau 0 / force 10 / snapshot 不变）；
  `--m81-activity-probe` → `docs/fixtures/m81/activity-report.json`
 （schema `digital-fly.m81.activity.v1`）；文档 `docs/m81-delay-compare.md`。

### 5.3 M82 DN 转向 probe 映射 + 沉默因果（DF-875）

**目标：** 把 M79 名单变成“候选执行器”，不要变成“自动接线”。

* 输入：M79 top20 + `opponent_dn_pair`（同型 L/R 对手）为候选池，
  上限 8 个 DN（防 fan-in 爆炸）。
* 探针（三步，全部 probe-only `graph_override=nil`，只改 readout 映射）：
  1. 映射：候选 DN spike → 差速 yaw/平面力（与 M10 同量纲，先旁路记录，不进 M11）；
  2. 方向性：`flow_pos/flow_neg` 下候选 DN 差分符号翻转（双向门）；
  3. 沉默因果：`restricting_outgoing` 清零候选 DN 传出（或上游 M81 前级），
     符号消失才算因果。沿用 M70/M75 模式：`silent 后符号仍在 = aftershock`。
* 门：
  * `dn_sign_flips_both_ways`（硬门，双向翻转）；
  * `silence_kills_sign`（硬门，沉默杀死符号）；
  * `pose_not_judged`（本里程碑不判走，只判 DN）；
  * `human_stop_expand_m10=true` 恒真；`expand_m10_still_human=true`。
* STOP：不得写 `M10Constants`；不得 hike force；不得 live lesion。
* CLI / 产物：`--m82-self-check`（候选解析 + 映射 smoke + live M10=6 不变）；
  `--m82-activity-probe` → `docs/fixtures/m82/activity-report.json`
 （schema `digital-fly.m82.activity.v1`，只存候选 DN 小表，不存全 DN 大数组）；
  文档 `docs/m82-dn-steering.md`，含人类候选名单表（index/type/pos/neg/gap/
  对手关系/沉默结果）。

### 5.4 M83 身体二选一（DF-876A / DF-876B）

人必须二选一，可先 A 后 B，不可跳过直接 M84。

**A. 高度跳线（DF-876A，忠于现有肌肉，快）：**
任务改回 TTMn/DLM/DVM 的自然读出：高度 thrust / pitch。
考核 looming→高度跳（起飞前跳），不再考核 yaw 跟踪。
改动：M11 高度通道重标定（mass/damping/thrust scale 引 FlyGym 参考，
ledger 标注 calibrated），平面/yaw 门降为记录项。
适合 1–2 刀封 P1+。

**B. 腿式差速线（DF-876B，真 P2，新分支；2026-09-18 三决策已定）：**
1. 加新线不动旧线：逃逸 6 线冻结（P1 证据不动），另起腿 readout 模块
   （2~4 腿 DN），两路力都推同一圆盘身体（腿和跳肌本来就都推身体）。
2. 先挖数据找左右对手对：M79 的 337 里已知至少一对真左右线，先从
   fixture + nodes.jsonl 里翻出来，零新探针；M82 的 8 根 7 同号，
   凑不成方向盘，不直接用。
3. 圆盘差速 + 各向异性摩擦：只有前进 + 转弯两个动作，往前滑、横移难，
   不做关节/步态/随机抖动（抖动只能来自脑 spike 的自然不齐）。
大脑不混乱三原则：方向保真（左线→左转）＋感觉回流（动了眼睛看到
世界滑动，M71 已有）＋剪线可证（剪左线即失左转）。验收三句话见 §7。
质量/阻尼/力标定重做，`mass=1/moment=1/force=10` 作废，
新值进 ledger + sensitivity sweep。
腿名单只在人批后进新 readout（不动 `M10Constants`），
否则永远 probe-only。

两线共享 STOP：不 hike 旧 force 冒充；不复用 TTMn 拮抗冒充转向；
M6/M7 不动。

产物：`docs/m83-body-choice.md`（A/B 参数表 + 人决策记录）+
`docs/fixtures/m83/activity-report.json`。

### 5.5 M84 新植物闭环跟踪（DF-877）

**目标：** 用对的植物重测“持续视觉→持续运动”。

* 协议：M74 慢鼓 + M63 同 patch 正反扫双保险，256 step，
  motion off，world_sampling on，M81 出门的前级（若有人批）+ M83 新身体。
* 门（写死，不得放水）：
  * `tracks_world_flow` = pose 符号跟 flow **且** `|Δyaw|>0.01 rad`
   （M75 教训：1e-4 不算）；
  * `lesion_kills_tracking`（M82 沉默 / M83 单侧 lesion 后跟踪消失）；
  * `static_not_walking`（static motors>0 但不跟踪 = aftershock 对照）；
  * 任一不满足仍 PASS 探针，但不得声称 P2 Done。
* STOP：不过门不得 hike force / 不得放宽 0.01 rad / 不得换单向门冒充。
* 产物：`docs/m84-closed-loop.md` + `docs/fixtures/m84/activity-report.json`
 （schema `digital-fly.m84.activity.v1`）。

### 5.6 M85 可塑性选路（DF-878，只选路不实现）

P4 预研，不写代码行为，只做解剖查询 + 文献门：

* 候选：habituation（视觉重复响应下降）先于联结学习（气味/奖赏回路证据更重）。
* 查询：habituation 相关类型（e.g. 视觉前级可塑位点候选）在 MaleCNS 的存在性 +
  突触可及性，不做全网 Hebbian。
* 产物：`docs/m85-plasticity-route.md`。明确“snapshot≠可塑性”，
  持久化继续只存真状态，不存偏好/性格字段。

---

## 6. 人拍板清单（按顺序，每项阻塞后续）

| # | 决策 | 选项 | 建议 |
|---|---|---|---|
| D1 | M80 是否关 live `motion_enabled` + bump m80 | a 关+bump / b 只 probe | **a（已决 2026-09-18，M80 已执行）** |
| D2 | P1 是否封存为 Done | 是 / 否 | **是**。hop 已满足黑点闭环，别再用 P2 尺子卡 P1 |
| D3 | M81 任一解锁后是否写 live | 写 / 不写 | 默认**不写**，先看三件套哪个真解锁 |
| D4 | M82 是否扩展 M10 + 名单 | 名单制 / 不扩 | 名单制，上限 4–8，沉默因果双硬门全过才扩 |
| D5 | M83 选 A 高度跳还是 B 腿差速 | A / B / A→B | **A→B（已决 2026-09-18，先 A 封 P1 再 B 真 P2）** |

以下仍自动 STOP，无需逐次问：NT 反号、加大换算/cap、加大 force/torque/
motion_scale、live 解剖切除、高通/L1 ON 写 live、解冻 M6/M7、放宽 0.01 rad 门。

## 7. 验收重定义（替换含混的“自然移动”）

* **P1 Done（封存）：** 锁定链 one-shot hop + `cns_driven_pose vs zero_motor` +
  sensory ablation / motor lesion 对照。位移量级不限，不要求重复 hop，
  不要求跟踪。M37–M50 证据归档即 Done。
* **P2 Done（重开后）：** M84 双门全过：`tracks_world_flow`（符号+0.01 rad）
  **且** `lesion_kills_tracking`。另需行为分布对照（速度/转角/saccade/
  停留 bout 与果蝇参考比分布，不只看均值，Core §14）。
* **反伪门：** static aftershock 对照常开；`cns_driven_pose` 只表示与零电机有差，
  不等于走；任何布尔值不得替代分布 + lesion。

## 8. 工程约定

* 快照：M80（若 D1=a）、M83（若扩展 M10/改身体）才 bump；
  M81/M82/M84 probe 不 bump envelope（沿用 M78/M79 的 `graph_override=nil` 惯例，
  probe-only 映射不进 `parameter_checksum`）。
* Ledger：M80/M81/M83 每个新参数必须先加行（来源/单位/默认值/关闭开关/
  sensitivity），再写码。沿用 `docs/parameter-ledger.md` 表头。
* `scripts/check.sh`：每里程碑追加 `scripts/mXX-check.sh` + `--mXX-self-check`
  + activity-probe fixture 链，与 M71–M79 同模式。全图探针要 SSD + 长时间，
  无 runtime 时跳过并明确提示（沿用现有 guard）。
* 文档：每里程碑一页 `docs/mXX-*.md`（本文件是 M80 计划页，不替代各探针页）；
  fixture 只存小表/计数，不存巨型 index 数组（沿用 M72 起 counts-only 惯例）。

---

## 附：关键证据索引

* M37 Δx≈1e-4 残差非行走；M38 拮抗≠主因、128-step 累积≠live 行为；
  M39/M40 late motors 与 LC4/GF 脱钩；
  M45 切 inh 解锁 Tm2 但不重复 LC4/GF（抑制是 limiter 但非全因）。
* M51–M55 hop-repeat 关闭（感官定时/解剖尺度/去 cap 均不替代 inh cut）。
* M56–M70 单盘→HSE→T4→宽场条：HSE Vm 无编码、T4 无对手、T4b 沉默后符号仍在。
* M71 2.5D 采样、M72 纹理到眼、M73 HS 同向、M74 慢鼓、M75 T4 沉默后符号仍在、
  M76 围墙棋盘仍 `t4_opponent=false`、M77 高通熄火、M78 L1 爆量 T4 不动、
  M79 转向 DN 在 M10 之外。→ 本计划 §2 三偏的全部实证来源。

*本计划本身是证据门控的：M81–M84 任一硬门不过，结论仍是“测到了没有”，
PASS 指测量成功，不指生物学成功。*
