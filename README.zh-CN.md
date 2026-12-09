# Digital Fly — MaleCNS v1.0 全连接组具身实验与避坑指南（M0–M104）

[English README](README.md) · [完整避坑手册与主题索引 (FINDINGS.md)](FINDINGS.md)

我们在 Apple Silicon（M4 Metal）上完整跑通了雄性果蝇全 CNS 连接组 **MaleCNS v1.0（166,700 个神经元 / 25,582,938 条有向边）** 的感觉—神经—力学闭环，并在严格禁止状态机、禁止脚本轨迹、禁止随意调大增益、强制 lesion 因果对照的条件下，完成了 **104 组可复现实验**。

## 开门见山：现阶段 6 条核心结论（先看再决定要不要踩坑）

如果你打算用 **“原始完整连接组 + 统一 LIF 神经元”** 直接驱动具身果蝇，以下 6 条实测结论可以帮你省掉数周弯路：

1. **数据源本身左眼缺了一半**：MaleCNS v1.0 原始标注里左眼 `R1-R6` 只有 **1,112** 个，右眼 **2,265** 个（差一倍，且残余左眼偏背侧看天、右眼看水平）。不做补偿，闭环果蝇天生左眼半盲，**16/16 次全部右偏**（[眼睛取证](docs/reports/m90-eye-forensics.md)）。
2. **裸连接组算不出视觉运动（EMD）**：在统一 LIF + 未校准突触下，我们依次实测了 2.5D 棋盘围墙、慢速光流鼓、非发放分级 lamina、5–50 ms `Tm3` 延迟线、分级+延迟组合、前级 5 ms 低通——**`T4`/`HS` 全部未出现超越噪声的对手方向选择性**；外部刺激会被未校准的全网背景雪崩（aftershock）淹没（如 `HSE` 收到 3,105 条传入边）（[前级低通](docs/reports/m104-frontend-lowpass.md)、[延迟谱](docs/reports/m95-delay-spectrum.md)）。
3. **紧张性抑制锁死了触觉脱墙**：撞墙时本体感觉细胞 `JO-EV1`/`SNch10` 为 **0 spikes**（被紧张性抑制压在 −76 mV）；即使探针切除全部 30 条抑制边释放脉冲（0→11 / 0→10），下一跳 `JO_R → DNp73_R` 仍无一致响应，且 `DNp73` 推力（−259）被 `DN1a` 视觉背景力（−2,724）淹没 10 倍，**0/24 次脱墙失败**（[双侧撞墙审计](docs/reports/m103-bilateral-wall-probe.md)）。
4. **选对运动通道比调视觉重要**：逃逸/飞行功率肌（`TTMn`/`DLM`/`DVM`/`b1`）无法驱动持续行走；改接腿部下行神经元对 `DN1a` 后，大脑立刻接管 **20:1** 的实时行走运动，但只有平滑漂移，无扫视（最大 3.2°/s vs 真蝇 ~200°/s）、无停顿与倒车（[腿部接线](docs/reports/m86-live-legs.md)、[MVP 审计](docs/reports/m89-mvp-audit.md)）。
5. **消费级 GPU 性能天花板**：Apple M4 上，16.6 万神经元仅 LIF 无边传播可达 **2.6×–3.6× 实时**（737 MiB 内存稳定跑 1 小时零异常）；但开启完整 **2,558 万边**全量传播后，实测约 **0.2× 实时**（模拟 1.024 秒耗时 ~5 秒）（[性能基线](docs/reports/runtime-baseline.md)）。
6. **总结论**：**连接组（接线图）≠ 可运行的动力学大脑。** 想让数字果蝇自然行动，必须走「连接组约束参数拟合」或「在明确断口处装配最小侵入神经假肢（Prosthetics）」，而不是继续在未校准全网里微调单个前级旋钮。

---

## 按问题快速查坑（不用翻 M1–M104 流水账）

| 你关心的问题 | 一手实测报告 | 原始 JSON 证据 |
|---|---|---|
| 为什么我的 MaleCNS 果蝇永远往右转？ | [m90-eye-forensics.md](docs/reports/m90-eye-forensics.md) | [m90](docs/fixtures/m90) |
| Apple Silicon Metal 跑 16.6 万节点 / 2558 万边有多快？内存泄漏怎么踩的？ | [runtime-baseline.md](docs/reports/runtime-baseline.md) | — |
| 原始 CSR 权重直接跑 LIF 为什么要么全静默要么全网爆炸？ | [FINDINGS.md §3](FINDINGS.md#3-为什么原始权重直接跑-lif-要么全静默要么全网雪崩) | [parameter-ledger.md](docs/reports/parameter-ledger.md) |
| 加了分级电位、延迟线、低通，为什么 T4/HS 还是算不出光流？ | [m104-frontend-lowpass.md](docs/reports/m104-frontend-lowpass.md)、[m95-delay-spectrum.md](docs/reports/m95-delay-spectrum.md)、[m93-graded-delay-combo.md](docs/reports/m93-graded-delay-combo.md) | [m104](docs/fixtures/m104)、[m95](docs/fixtures/m95)、[m93](docs/fixtures/m93) |
| 怎么从全 CNS 挖掘可驱动行走的下行神经元对（DN1a）？ | [m83b-mining.md](docs/reports/m83b-mining.md)、[m86-live-legs.md](docs/reports/m86-live-legs.md) | [m86](docs/fixtures/m86) |
| 撞墙为什么脱不了困？切掉抑制边之后卡在哪一跳？ | [m103-bilateral-wall-probe.md](docs/reports/m103-bilateral-wall-probe.md)、[m100–m102](docs/reports/m102-disinhibition-cut.md) | [m103](docs/fixtures/m103)、[m100–m102](docs/fixtures/m102) |
| 诚实 MVP 审计：哪些通过了、哪些没通过？ | [m89-mvp-audit.md](docs/reports/m89-mvp-audit.md) | — |

完整深度复盘请直接看 **[FINDINGS.md](FINDINGS.md)**。

---

## 本开源仓库保留了什么

为了方便他人直接复用，本仓库已剔除内部归档中的 90+ 个历史单次实验探针脚本，只保留**真正可复用的工程底座 + 精选一手证据**：

- **`ETL/`**：MaleCNS v1.0 可复现下载、SHA-256 校验、CC BY 许可检查、Arrow→CSR 转换、以及 `R1-R6` 复眼格子重建脚本（详见 [ETL/README.md](ETL/README.md)）。
- **`Sources/DigitalFlyApp/`**：干净可编译的 Swift + Metal 引擎（CPU Oracle / Metal CSR LIF、E/I 分离电导、反转电位、weight cap、per-neuron 分级释放/延迟环/时间常数）、2.5D 世界视觉采样、`DN1a`/`DNp73` 腿部差速力学身体与 macOS 透明 overlay。
- **`docs/reports/` 与 `docs/fixtures/`**：支撑上述全部结论的一手实验文档与机器可读 JSON 实测数据。

---

## 快速验证（无需下载大数据集）

需要 macOS 14+（Apple Silicon）、Xcode Command Line Tools（含 Metal Toolchain）与 `xcodegen`：

```sh
./scripts/check.sh
```

一条命令完成工程生成、编译、XCTest（含 CPU/Metal 数值对齐、E/I 分离电导、分级与 per-neuron tau 测试）、二进制 `--self-check` 以及 `ETL/` Python 单元测试。

若需运行完整 166,700 节点 / 2,558 万边数据，请按 [ETL/README.md](ETL/README.md) 下载并生成 `data/generated/full` 后执行：

```sh
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --benchmark --duration-seconds 10 --runtime-dir data/generated/full
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --demo-walk --steps 2048
```
