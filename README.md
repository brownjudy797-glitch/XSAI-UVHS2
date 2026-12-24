# 四核 XSAI · F0 / F3 · PCIe RC

**此分支是可离线核对的工程快照。** 最新可取得的材料包括四核 Linux 设备树、OAI 源码差异（含 U10）和 U12 的上下文查询程序。完整四核 RTL、FPGA 构建目录、位流、内核镜像、Runtime 数据库和 U12 主机联测脚本未收录。不能用双核顶层替代四核顶层。

[返回双核主线](https://github.com/brownjudy797-glitch/XSAI-UVHS2/tree/main) · [AIRAN 软件与硬件入口](https://github.com/brownjudy797-glitch/XSAI_AIRAN) · [实验记录](quad/evidence/README.md)

## 先核对四核材料

```bash
git clone --single-branch --branch codex/quad-xsai-coherent https://github.com/brownjudy797-glitch/XSAI-UVHS2.git
cd XSAI-UVHS2
python3 -B quad/check.py
# Linux 上安装 dtc 和 C 编译器后，再运行设备树重编和日志回放
python3 -B quad/check.py --native
```

第一条检查命令只需 Python 3.8+。第二条额外比较重编的 DTB 与原始启动包中的摘要，用合成日志测试分段读取、释放、重连和已有会话。两项检查均不访问板卡或射频设备。根目录的 `verify_snapshot.py` 只验证继承的双核材料。

## 硬件与软件如何对应

| 模块 | 配置和阅读入口 |
|---|---|
| CPU | XSAI MinimalMatrixConfig，F0 与 F3 各两个 hart。[设备树](quad/boot/airan.dts) 声明每核 50 MHz，时基 1 MHz，启用 RVV。频率字段不能代替最终时序报告。 |
| DDR | 这套配置使用 F0 DDR，Linux 声明从 `0x80000000` 开始的 14 GiB。F3 访问同一内存。 |
| PCIe | F0 Root Port → xHCI 扩展卡 → USB 3.0 → B210。设备树中 QDMA 主桥声明 `dma-coherent`，DMA 窗口为 `0xa4000000–0xa7ffffff`。该属性依赖配套硬件，不可直接套到旧非一致性镜像。 |
| OAI | [四核补丁](quad/oai/quad.patch) 包括调度、接收路径、HARQ 反馈、U10 功控保护及 RU 退出顺序。 |
| UE | [U12 查询程序](quad/ue/ctx.c) 读取单 UE 的 `gnb.log`，保存扫描位置到 `ctx.state`。每轮需独立目录。只判断旧上下文释放，不能证明新会话已建立。 |

## 在 OAI 基线上检查补丁

从本仓库根目录运行，确保新建目录不存在。上游仓库可能需要另行授权。

```bash
patch="$PWD/quad/oai/quad.patch"
git clone --branch low-performance-fpga https://github.com/user577172/oai.git ../oai-quad
cd ../oai-quad
git switch --detach c1c0508849668fb94894fb79ad150864026e68fb
git apply --check "$patch" && git apply "$patch"
```

补丁合并了编译机可取得的 OAI 工作树差异与分阶段构建选用的候选源文件。已核对补丁适用的基线，未从该补丁完整重建 gNB。实验二进制的摘要仅供比对。运行环境、SIM 数据、登录凭据和第三方工具授权不随仓库分发。

## 版本边界

四核材料集中在 [quad](quad)。[双核说明](DUAL.md) 与原目录供对照。四核分支未修改双核标签，也未把短时 UDP 通信记为持续稳定通过。
