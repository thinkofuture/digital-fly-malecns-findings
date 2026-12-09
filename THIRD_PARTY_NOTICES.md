# Third-party notices

## MaleCNS v1.0

M0 的电路档案和 M1 runtime ETL 使用了 Janelia FlyEM MaleCNS v1.0 的公开 body annotations、body neurotransmitter annotations 和完整 connectome weights。该数据集按 **CC BY 4.0** 提供；这些原始文件只在本地被忽略的 `data/raw/` 中保存，不复制进 Git。supplemental max-flow archive 仅保留作 circuit evidence，不进入 runtime graph。M1 的精确 URL、大小、SHA-256、仓库 commit 和生成物归属见 [ETL/malecns-manifest.json](ETL/malecns-manifest.json) 及每次运行生成的 `attribution.txt`。

运行时未混入 FlyWire 的 CC BY-NC 派生数据；`ETL/check_license.py` 在构建后验证该隔离和 manifest provenance。

- 官方下载页：<https://male-cns.janelia.org/download/>
- body annotations：<https://storage.googleapis.com/flyem-male-cns/v1.0/connectome-data/flat-connectome/body-annotations-male-cns-v1.0-minconf-0.5.feather>
- supplemental 数据与代码：<https://github.com/flyconnectome/2025malecns>
- 许可：<https://creativecommons.org/licenses/by/4.0/>

## Apple SDK

AppKit、Metal 和 XCTest 来自 macOS/Xcode SDK，使用时受 Apple SDK 许可约束；本项目不重新分发这些 SDK。
