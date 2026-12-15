# 双核 XSAI · UVHS-2 F0 · PCIe Root Port

2026-12-15 冻结的双核工程。恢复基线时认准 `linux_smp_pcie_rc_llcfix` 和下方 PDI 摘要。四核实验与优化版 OAI 独立维护。

| 项目 | 核查结果 |
|---|---|
| CPU | MinimalMatrixConfig，2 个 hart，CPU 50 MHz，RTC 1 MHz，珠江一致性互联 |
| 平台 | F0，GPIO APCP3–5，DDR4 APCP21–23。RC 约束使用 HGCP11 的 4 条 lane |
| 设备路径 | 香山 Linux → PCIe Root Port → xHCI 扩展卡 → USB 3.0 → B210。General Bus 用于管理和 PPP |
| 布线后时序 | WNS +0.017 ns，WHS +0.010 ns，WPWS 0.000 ns，三类失败端点均为 0。原报告保留 ELF 映射告警标记 |
| 启动 | Linux 6.6，两核上线，UHD 识别 B210，寄存器回环通过 |
| 软件验证 | RFsim 双向 IP、SA 注册、PDU 会话和核心网 UDP 测试通过。未据此认定真实空口或持续 IQ 吞吐达标 |

## 离线复核

在仓库根目录用 Python 3.8 或更高版本运行。脚本仅使用标准库，临时目录内重新生成并逐字节比较五个顶层文件，校验五个 LLC 模板、配置和摘要，最后执行三项启动二进制解释器测试。

```bash
python3 -B verify_snapshot.py
```

若有 Verilator 5.032，可在 Linux 下额外运行复位、启动地址和中断测试。

```bash
cd airan_soc
p=profiles/linux_smp_pcie_rc_llcfix
out=$(mktemp -d)
verilator --binary --timing -j 2 -Wno-fatal --top-module tb_smp_control --Mdir "$out/obj" \
  rtl/airan_control.v "$p/build/rtl/airan_smp_rc_control.v" "$p/tests/tb_smp_rc_control.sv"
"$out/obj/Vtb_smp_control"
```

## 找回原始版本

- [双核顶层、约束、软件与测试](airan_soc/profiles/linux_smp_pcie_rc_llcfix) 保留原站点目录结构。部分 Tcl 和文件清单依赖原机绝对路径。生成请求里的候选状态属于生成时元数据，实际验证见[时序报告](airan_soc/profiles/linux_smp_pcie_rc_llcfix/build/routed_signoff.json)、[离线检查](evidence/build-checked.txt)和[上板摘录](evidence/board-results.txt)。
- [生成器和内核](generator) 含提交号、子模块版本和本地差异。CPU 使用 [XSAI](https://github.com/OpenXiangShan/XSAI) 与 [双核生成参数](airan_soc/experiments/runs/bringup-2c/b8716ef9bda8e77c/generation-request.json)。保留 LLC 延迟读时钟修复及原始文件摘要。仓库里的 648 字节 boot-smp.bin 只用于离线单测。
- PDI SHA-256 为 `96fb222d3d88f438a89e12b1e8e60855b8ed7708344bbd68525fc1b4483242f1`。PDI、运行数据库、生成的 CPU RTL、DCP、内核、完整启动包和站点配置保存在原机受限快照中。GitHub 保存[关键文件摘要](evidence/site-files.sha256)，不包含许可、私钥、SIM 配置或完整构建环境。
- 在原机快照根目录执行下面的只读检查。第一行核对清单身份，第二行检查快照内容。若需恢复，先在隔离目录核对符号链接和绝对路径，再在具有原工具、IP 和授权的环境下使用 `tools/verify_release.py` 复核。没有进行从零重建或重新下载测试。

```bash
sha256sum -c manifest.sha256
sha256sum --quiet -c files.sha256
```

## 后续实验

见[复数计算与多核研究记录](docs/XSAI-5G-ISA-20261215.md)。[low-performance-fpga](https://github.com/user577172/oai/tree/low-performance-fpga) 是后续实时性对照候选。先在独立目录对比相同参数下的处理时延和超期次数，保留双核已验证版本。射频测试另行安排。
