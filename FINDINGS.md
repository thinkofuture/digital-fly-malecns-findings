# MaleCNS v1.0 全连接组具身实验：避坑手册与主题索引（M0–M104）

本文把内部 104 个里程碑（M0–M104）的所有高价值实测结果，按**研究与工程踩坑主题**压缩整理为 6 个板块。每个结论都附有对应的一手实验报告与原始 JSON 数据路径，方便后来者直接查阅，避免重复踩坑。

---

## 快速导航

1. [坑 1：MaleCNS v1.0 源数据的左眼残缺陷阱](#1-坑-1malecns-v10-源数据的左眼残缺陷阱)
2. [坑 2：Apple Silicon Metal 全 CNS 算力与内存泄漏基线](#2-坑-2apple-silicon-metal-全-cns-算力与内存泄漏基线)
3. [坑 3：为什么原始权重直接跑 LIF 要么全静默要么全网雪崩](#3-坑-3为什么原始权重直接跑-lif-要么全静默要么全网雪崩)
4. [坑 4：为什么视觉光流（T4/HS EMD）在统一 LIF 上全线证伪](#4-坑-4为什么视觉光流t4hs-emd在统一-lif-上全线证伪)
5. [坑 5：运动执行器选错肌肉 vs DN1a 腿部差速的真实表现](#5-坑-5运动执行器选错肌肉-vs-dn1a-腿部差速的真实表现)
6. [坑 6：触觉脱墙为什么卡死（从紧张性抑制到下游衰减全链路定位）](#6-坑-6触觉脱墙为什么卡死从紧张性抑制到下游衰减全链路定位)
7. [下一步该怎么走（给后来者的架构建议）](#7-下一步该怎么走给后来者的架构建议)

---

## 1. 坑 1：MaleCNS v1.0 源数据的左眼残缺陷阱

- **现象**：闭环行走实验里，果蝇 **16/16 次全部向右偏转**，即使把 2.5D 场景左右镜像翻转（M85），依然右偏。起初误以为是雄性果蝇解剖不对称。
- **取证结果**（M90）：
  - 直接回查 MaleCNS v1.0 原始标注表 `body-annotations-male-cns-v1.0-minconf-0.5.feather`：
    - `R1-R6` 光感受器：**左眼 1,112 个 vs 右眼 2,265 个（1 : 2.04）**，而真实果蝇双眼对称各约 ~4,500 个；
    - 下游 `L1`（884 L / 892 R）和 `L2`（886 L / 893 R）是左右平衡的；
    - 残余左眼小眼平均仰角 **0.80 rad**（偏向上看天），右眼平均仰角 **0.32 rad**（正视赤道墙面）。
- **避坑建议**：
  - 使用 MaleCNS v1.0 做双目视觉具身仿真时，**不要把右偏当成生物特性**，那是数据集左视网膜欠重建导致的。
  - 若需要左右对称行走，必须在数据层显式声明并处理左眼缺失（如对称补全/镜像假肢，并记录为非原始测量输入）。
- **一手证据**：[docs/reports/m90-eye-forensics.md](docs/reports/m90-eye-forensics.md) · [ETL/malecns-manifest.json](ETL/malecns-manifest.json) · [ETL/photoreceptor_lattice.py](ETL/photoreceptor_lattice.py)

---

## 2. 坑 2：Apple Silicon Metal 全 CNS 算力与内存泄漏基线

- **测试平台**：Mac mini (`Mac16,10`), Apple M4 (10-core), 16 GB RAM, Float32 Metal CSR/LIF, `dt = 1 ms` (1 kHz 名义步频)。
- **实测数据**：
  - **节点与边规模**：MaleCNS v1.0 release 保留 **166,700** 个非胶质神经元（论文标题 166,691，差 9 行有效注释）、**25,582,938** 条有向边。
  - **无边传播驻留 LIF**：1 小时连续跑完 **9,284,029 步**，**2.579× 实时**（单步 0.388 ms），峰值物理内存 **737 MiB**，数值异常 **0**。
  - **开启完整 2,558 万边传播**：单次全发放压力测试耗时 ~50 ms；实际闭环（M103 24 组 1,024 步实测）每模拟 **1.024 秒** 需真实耗时 **4.88–5.21 秒**，即约 **0.2× 实时**。
- **避坑提醒（Metal 内存泄漏）**：
  - 初版 1 小时压测物理内存飙到 **2.15 GiB**（每步约 149.5 字节滞留）。根因是高频 Metal command buffer / encoder 的 Objective-C 临时对象未及时回收。在单步 `executeStep` 外层套 `autoreleasepool` 后，1 小时内存稳定在 **541–737 MiB**。
- **一手证据**：[docs/reports/runtime-baseline.md](docs/reports/runtime-baseline.md) · [Sources/DigitalFlyApp/NeuralEngine.swift](Sources/DigitalFlyApp/NeuralEngine.swift) · [Sources/DigitalFlyApp/Metal/Probe.metal.src](Sources/DigitalFlyApp/Metal/Probe.metal.src)

---

## 3. 为什么原始权重直接跑 LIF 要么全静默要么全网雪崩

从 M13 到 M28，我们一步步逼近可工作的全网数值基线，发现以下每一关都必须过，否则网络毫无意义：

1. **原始突触计数直接当电流（M13）**：全网几乎全静默，电机 0 发放。
2. **一刀切高换算（M14，15 mV/count）+ 全正权**：立刻全局癫痫式爆发。
3. **加入源神经元共识神经递质符号（M15）**：ACh `+1`、GABA/Histamine/Glutamate `-1`；但在 CUBA 电流模型下，强抑制边会把膜电位拉穿到 **−1,000 mV 以下**。
4. **加入文献反转电位 COBA（M16，`E_exc=0 mV, E_inh=-80 mV`）+ E/I 分离电导（M17）**：用隐式 Euler 保证膜电位稳守在 `[-80, 0] mV` 区间内，且混合兴奋/抑制输入能产生真实的分流抑制（shunting）。
5. **降到 1 mV/event（M26）+ `synapse_weight_cap = 15`（M28）**：冷却了高权边雪崩，使单脉冲不至于一跳炸穿整张图。
6. **全局突触时间常数 `tau = 5 ms` 反而引爆网络（M27）**：全局开启 5 ms 突触持久化会让视觉 L1 发放量从 41 暴增到 441，被迫维持 live `tau = 0`。

- **一手证据**：[docs/reports/parameter-ledger.md](docs/reports/parameter-ledger.md) · [Sources/DigitalFlyApp/M8NTSign.swift](Sources/DigitalFlyApp/M8NTSign.swift)

---

## 4. 为什么视觉光流（T4/HS EMD）在统一 LIF 上全线证伪

从 M56 到 M104，我们投入了近一半的实验验证“能不能仅靠 MaleCNS 拓扑 + 前级生物机制，在 T4/HS 上涌现出真实的方向选择性运动检测（EMD）”：

| 实验变体 | 里程碑 | 实测结果 | 结论 |
|---|---|---|---|
| 单盘 / 宽场条 / 2.5D 棋盘围墙 + 慢鼓光流 | M56–M76 | 8 个 HS 全同向去极化；切掉全部 T4b（11 万边）或全部 T4（48 万边）后微弱 yaw 符号仍在 | 所谓方向差是全网雪崩伪影（aftershock），非 T4 驱动 |
| 亮度高通 / L1 ON 补丁 | M77–M78 | 高通使正转熄火；L1 ON 让 L1 暴涨至 ~20,000 但 T4 无对手 | 感官输入补丁穷尽 |
| 非发放分级 lamina（R/L1/L2 4,837 细胞） | M88 | 前级零发放正常，但反而把 T4 方向差抹平（42–77 → 2–9） | 证伪“分级即解锁对手” |
| `Tm3` 差分延迟线（10/30 ms）及 5 档延迟谱（5/10/20/30/50 ms） | M91, M92, M95 | 仅 d10/d30 出现极弱门，中间 d20 为 false（无调谐曲线），且沉默 Tm3 后仍在 | 噪声级平衡起伏，非真实延迟 EMD |
| 分级 lamina + `Tm3` 延迟组合 | M93 | `beats_alone = false`，HS 镜像全 false | 组合并未产生新对手 |
| 前级专属 5 ms 低通（per-neuron tau） | M104 | 仅将弱门从 fast 漂移到 med，`unlocks = false`，HS 全 false | 单靠前级时间常数无法解锁 EMD |

- **根本原因**：果蝇 T4/T5 的方向计算依赖**亚细胞树突非线性分流/乘法交互、细胞类型特异的静息工作点与精确突触增益**；在统一 LIF + 未拟合全网（如 `HSE` 有 3,105 条传入边）里，外部光流信号还没到 HS 就被全网背景活动淹没。
- **一手证据**：[docs/reports/m80-execution-plan.md](docs/reports/m80-execution-plan.md) · [docs/reports/m88-graded-lamina.md](docs/reports/m88-graded-lamina.md) · [docs/reports/m93-graded-delay-combo.md](docs/reports/m93-graded-delay-combo.md) · [docs/reports/m95-delay-spectrum.md](docs/reports/m95-delay-spectrum.md) · [docs/reports/m104-frontend-lowpass.md](docs/reports/m104-frontend-lowpass.md)

---

## 5. 运动执行器选错肌肉 vs DN1a 腿部差速的真实表现

- **早期误区（M10–M79）**：最初选的 6 个运动通道（`TTMn L/R`, `DLM`, `DVM`, `b1 L/R`）本质是**起跳逃逸与飞行功率肌**。它们能做出 P1 高度跳（M83A，lesion 方向全过），但拿它们做行走转向只会产出 `1e-4 rad` 的噪声残差。
- **正确突破（M83B / M86）**：
  - 扫描全 CNS 1,358 个下行神经元（DN），挖出左右对手对 **`DN1a`（L=2779 / R=4287）**，接入圆盘差速 + 各向异性摩擦（前向阻尼 2.0 / 侧向阻尼 8.0）。
  - 接入 live 后，腿驱动在运动中占 **20:1 主导**（关闭腿执行器同脉冲下位移从 0.338 骤降到 0.017），剪断单侧即按预期改变偏航。
- **诚实行为分布审计（M89）**：
  - 速度中位数 **15.1 mm/s**（与果蝇 Buridan 文献 6.5–13.6 mm/s 同量级）；
  - **但最大角速度仅 3.2°/s**（真实果蝇扫视 saccade 阈值 200°/s，差两个数量级）；
  - 轨迹近乎直线平滑漂移（straightness ≈ 1.00），无停顿/倒车、无左转、撞墙钉死。
- **一手证据**：[docs/reports/m83b-mining.md](docs/reports/m83b-mining.md) · [docs/reports/m83b-walking.md](docs/reports/m83b-walking.md) · [docs/reports/m86-live-legs.md](docs/reports/m86-live-legs.md) · [docs/reports/m89-mvp-audit.md](docs/reports/m89-mvp-audit.md)

---

## 6. 触觉脱墙为什么卡死（从紧张性抑制到下游衰减全链路定位）

果蝇一撞墙就钉死（M87）。我们用 M99–M103 逐跳做了一次完整的神经取证，**证明了在未校准全网里“局部切抑制”依然走不通**：

1. **M99**：开/关全部本体感觉（proprioception）逐位一致（motors 627/627，DN1a_R 265/265）——外周触觉注入对身体零影响。
2. **M100**：直读 4 个本体感觉细胞，发现全部 **0 spikes**，膜电位被按在静息电位（−65 mV）之下：`JO` 约 **−76.5/−74.5 mV**（逼近 `E_inh=-80 mV`），`SNch10` 约 **−71/−70 mV**。
3. **M101**：审计传入边，定位到右侧存在**紧张性抑制墙**（如 `AMMC026` 压住 `JO_R`，`DNge142`/`DNg98`/`AN05B` 压住 `SNch10_R`，抑制事件比兴奋多 8–10 倍）。
4. **M102**：探针切除指向 `JO_R`/`SNch10_R` 的全部 **30 条抑制边**，成功释放脉冲（`JO_R` 0→11，`SNch10_R` 0→10），但身体仍未脱墙。
5. **M103（2026-09-26 最终证伪）**：
   - 将 `DNp73`（L=410 / R=327）接进 live 腿差速后，四面墙 24 组 ON/OFF 实测：**0/24 脱墙**（`NO_CAUSAL_UNSTICK`）；
   - 将 M102 去抑制切除 + M103 `DNp73` 组合实测：**0/24 脱墙**（`NO_COMBINED_CAUSAL_UNSTICK`）；
   - 下游传递审计定位到下一个断口：虽然 `JO_R → DNp73_R` 在连接组中有直连边（权重 39），但跨 3 个随机种子 `JO_R` 释放的脉冲**未能一致驱动 `DNp73_R` 膜电位或发放**；且 `DNp73` 产生的内向力（−259.94）在 `DN1a` 背景总力（−2,724.57）面前小了一个数量级，根本扳不动身体。

- **一手证据**：[docs/reports/m87-wall-feel.md](docs/reports/m87-wall-feel.md) · [docs/reports/m100-proprio-readout.md](docs/reports/m100-proprio-readout.md) · [docs/reports/m101-proprio-gatekeepers.md](docs/reports/m101-proprio-gatekeepers.md) · [docs/reports/m102-disinhibition-cut.md](docs/reports/m102-disinhibition-cut.md) · [docs/reports/m103-bilateral-wall-probe.md](docs/reports/m103-bilateral-wall-probe.md) · [docs/fixtures/m103/](docs/fixtures/m103)

---

## 7. 下一步该怎么走（给后来者的架构建议）

这 104 次实验明确划出了边界：**纯拓扑接线图 + 统一参数 LIF + 零外周建模**，只能证明“连接组确实能做简单反射与因果通路闭环”，无法自然涌现出流畅的视觉导航、避障和长期行为。

如果要继续推进，建议二选一：

1. **神经科研路线（Connectome-Constrained Parameter Fitting）**：参考 *Nature* 2024 连接组约束视觉网络范式，固定 MaleCNS 拓扑，在 PyTorch/JAX 中按细胞类型优化静息电位、时间常数、E/I 突触增益，并修复左眼缺失数据。
2. **人工生命 / 具身系统路线（Minimal-Invasion Neural Prosthetics）**：保留连接组作为决策核心（要求大脑 lesion 测试必须失效，绝不退化为状态机），但在上述 4 个已被证伪的断口处安装显式、可开关的**最小侵入神经假肢**：
   - 左眼视网膜对称补全假肢；
   - 视觉前级 EMD / looming 生理算子假肢；
   - 触觉外周去抑制/转导假肢；
   - 胸神经节 VNC CPG（步态/扫视/停顿）力学假肢，并在此基础上推进真正的 **P4 可塑性与个体史（习惯化 + 联结学习）**。
