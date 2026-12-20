<div align="center">

# Digital Fly — MaleCNS v1.0 全连接组避坑实录

**把一只拥有 166,700 个神经元的完整果蝇连接组接进 Apple Silicon 闭环，到底会发生什么？**

[![Platform](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-black?style=flat-square)](#快速验证)
[![Connectome](https://img.shields.io/badge/Data-MaleCNS%20v1.0%20(CC%20BY%204.0)-blue?style=flat-square)](THIRD_PARTY_NOTICES.md)
[![Experiments](https://img.shields.io/badge/实测里程碑-M0%E2%80%93M104-emerald?style=flat-square)](FINDINGS.md)
[![License](https://img.shields.io/badge/Code-MITNC--1.0-red?style=flat-square)](LICENSE)

[English README](README.md) · [完整避坑手册 (FINDINGS.md)](FINDINGS.md) · [ETL 数据说明](ETL/README.md)

</div>

---

> **姊妹仓库（FlyWire v783 开环决策审计）**：参见 [`thinkofuture/digital-fly-flywire-findings`](https://github.com/thinkofuture/digital-fly-flywire-findings)。在 138,639 神经元的 FlyWire v783 静态 LIF 全脑模型上完成 13 项递进控制实验（Exp 1 到 Exp 10b，3,630 次蒙特卡洛独立重放），测算微观放大、单脉冲翻转脆弱性与全脑状态贝叶斯预测上限，并向 1k+★ 上游仓库提交了左右标反纠偏 [`eonsystemspbc/fly-brain#13`](https://github.com/eonsystemspbc/fly-brain/issues/13)。

这是我个人的独立实验项目（开发与数据分析过程借助了 AI 辅助），最初只想验证一个问题：

> **如果我把完整的 MaleCNS v1.0 果蝇全中枢神经连接组（`166,700` 神经元 / `2,558 万` 有向边）直接接进 Mac 的感觉—神经—物理闭环——不写任何行为状态机、不写脚本轨迹、严格做 lesion 因果检验——它能不能自己长出自然的行走与避障？**

连续做了 **104 组对照实验（M0–M104）** 后，我摸清了这条路的硬边界。现在我把**可复用的底座代码 + 精选实测证据**整理开源，希望后来者可以直接抄近道，不用重复踩我踩过的坑。

---

## 开门见山：我踩完的 6 个核心结论

| # | 结论 | 实测数据 | 证据 |
| :-: | :--- | :--- | :---: |
| **1** | **原始数据集左眼少了一半** | MaleCNS v1.0 左眼 `R1-R6` 仅 **1,112** 个，右眼 **2,265** 个（`1:2.04`），且残余左眼偏向上看天。不做补偿，闭环 **16/16** 全右偏。 | [M90](docs/reports/m90-eye-forensics.md) |
| **2** | **统一 LIF 算不出视觉光流** | 试遍分级 lamina、`5–50 ms` 延迟线、分级+延迟组合、前级 `5 ms` 低通，`T4`/`HS` 均未产生超越噪声的对手运动检测（EMD）。 | [M95](docs/reports/m95-delay-spectrum.md) · [M104](docs/reports/m104-frontend-lowpass.md) |
| **3** | **紧张性抑制锁死触觉脱墙** | 撞墙时 `JO`/`SNch10` 为 **0 spikes**（被按在 `−76 mV`）；切掉全部 30 条抑制边释放脉冲后，下一跳 `JO_R → DNp73_R` 依然断掉，**0/24** 脱墙。 | [M103](docs/reports/m103-bilateral-wall-probe.md) |
| **4** | **选对下行神经元比调视觉关键** | 逃逸/飞行肌（`TTMn`/`DLM`/`DVM`/`b1`）没法走路；改接腿部 `DN1a` 后立刻实现 **20:1** 大脑驱动行走，但仅平滑漂移（最大 `3.2°/s`，无扫视）。 | [M86](docs/reports/m86-live-legs.md) · [M89](docs/reports/m89-mvp-audit.md) |
| **5** | **消费级 GPU 的真实算力墙** | Apple M4 上无边传播 LIF 可达 **2.6×–3.6× 实时**（1 小时稳定 `737 MiB`）；开启完整 **2,558 万边**后降至 **~0.2× 实时**（模拟 `1.024s` 耗时 `~5s`）。 | [性能基线](docs/reports/runtime-baseline.md) |
| **6** | **接线图 ≠ 能直接跑的大脑** | 裸连接组能证明因果反射，但涌现不出自然行动。想继续往前，必须做生物参数拟合，或在明确断口处装配可开关的“外周假肢”。 | [完整手册](FINDINGS.md) |

---

## 一眼看懂：整条闭环究竟卡在哪

```mermaid
flowchart LR
    W["2.5D 世界"] --> E["复眼 R1-R6<br/>⚠️ 左 1112 vs 右 2265"]
    E --> V["视叶 T4/HS<br/>❌ 无超噪声 EMD"]
    W --> T["撞墙触觉 JO/SNch10<br/>❌ 0 spikes (-76 mV)"]
    V --> B["完整 MaleCNS (Metal)<br/>⚠️ 约 0.2x 实时"]
    T -. "切 30 条抑制边" .-> D["DNp73 下游传递<br/>❌ 推力被 DN1a 淹没 10:1"]
    B --> L["DN1a 腿部下行对<br/>✅ 20:1 大脑主导行走"]
    L --> P["简化力学身体<br/>⚠️ 持续右偏、撞墙钉死"]
    P --> W
```

---

## 按坑速查索引（不用翻 M1–M104 流水账）

| 如果你正在困惑…… | 直接看这份一手报告 | 原始 JSON |
| :--- | :--- | :--- |
| 为什么 MaleCNS 果蝇永远往右画圈？ | [m90-eye-forensics.md](docs/reports/m90-eye-forensics.md) | [manifest](ETL/malecns-manifest.json) |
| Apple Silicon Metal 跑 16.6 万节点 / 2558 万边有多快？2GB 内存泄漏怎么修的？ | [runtime-baseline.md](docs/reports/runtime-baseline.md) | — |
| 为什么原始权重直接跑 LIF 要么全静默、要么全网爆炸？ | [FINDINGS.md §3](FINDINGS.md#3-原始权重直接跑-lif要么全静默要么全网雪崩) | [参数账本](docs/reports/parameter-ledger.md) |
| 为什么加了分级电位、延迟线、低通，T4/HS 还是算不出光流？ | [m88](docs/reports/m88-graded-lamina.md) · [m93](docs/reports/m93-graded-delay-combo.md) · [m95](docs/reports/m95-delay-spectrum.md) · [m104](docs/reports/m104-frontend-lowpass.md) | [m104](docs/fixtures/m104) |
| 怎么从全 CNS 挖出真正能驱动行走的 `DN1a`？ | [m83b-mining.md](docs/reports/m83b-mining.md) · [m86-live-legs.md](docs/reports/m86-live-legs.md) | [m86](docs/fixtures/m86) |
| 撞墙脱困到底一跳一跳断在了哪里？ | [m100](docs/reports/m100-proprio-readout.md) · [m101](docs/reports/m101-proprio-gatekeepers.md) · [m102](docs/reports/m102-disinhibition-cut.md) · [m103](docs/reports/m103-bilateral-wall-probe.md) | [m103](docs/fixtures/m103) |
| 诚实的行为审计：到底哪些过了、哪些没过？ | [m89-mvp-audit.md](docs/reports/m89-mvp-audit.md) | — |

---

## 这个开源仓库里保留了什么

我把个人归档里 90 多个一次性探针脚本全部剥离了，只留下对别人真正有用的部分：

- **`ETL/`** — MaleCNS v1.0 可复现下载、SHA-256 校验、CC BY 许可检查、Arrow→CSR 转换与 `R1-R6` 复眼格子构建。
- **`Sources/DigitalFlyApp/`** — 干净可编译的 Swift + Metal 引擎（CPU/Metal 数值对齐、E/I 分离电导、反转电位、weight cap、per-neuron 分级释放/延迟环/时间常数）。Shader 采用运行时编译，**无需下载离线 Xcode Metal Toolchain**。
- **`docs/reports/` 与 `docs/fixtures/`** — 支撑上述全部结论的精选一手报告与原始 JSON 数据。

---

## 快速验证

环境要求：**macOS 14+（Apple Silicon）**、Xcode Command Line Tools、[`xcodegen`](https://github.com/yonaskolb/XcodeGen)。

```sh
# 无需下载任何大数据集：自动生成工程、构建、跑完 XCTest（含 Metal/CPU 对齐）与 ETL 单测
./scripts/check.sh
```

<details>
<summary><strong>运行完整 166,700 神经元 / 2,558 万边 MaleCNS v1.0 数据（约 1.5 GB）</strong></summary>

```sh
# 1. 下载并构建 MaleCNS v1.0 运行时（详见 ETL/README.md）
python3 -m venv .venv && .venv/bin/pip install -r ETL/requirements.txt
.venv/bin/python ETL/fetch.py --manifest ETL/malecns-manifest.json --raw-dir data/raw
.venv/bin/python ETL/etl.py full --manifest ETL/malecns-manifest.json --raw-dir data/raw --output data/generated/full
.venv/bin/python ETL/photoreceptor_lattice.py --runtime-dir data/generated/full --raw-dir data/raw

# 2. 跑 Metal 吞吐基准测试或闭环 DN1a 行走演示
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --benchmark --duration-seconds 10 --runtime-dir data/generated/full
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --demo-walk --steps 2048
```

</details>

---

## 许可与说明

- **代码许可**：MIT + NO CLAUDE License（MITNC-1.0）（[LICENSE](LICENSE)）
- **连接组数据** *（需自行下载，不随仓库分发）*：MaleCNS v1.0，CC BY 4.0（[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)）
- **创作说明**：本项目为个人独立探索作品，实验脚本编写与文档整理过程中借助了 AI 辅助。
