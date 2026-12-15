# F0 双核 PCIe RC 版终端

在 suat 主机上连接已经启动的香山 Linux。

    bash /home/suat/nexst-uvhs2/airan_soc/software/gbus_terminal/open_gbus_console.sh

显示 xiangshan-gbus:~# 后，可以执行以下只读检查。

    uname -mr
    cat /sys/devices/system/cpu/online
    cat /sys/bus/usb/devices/2-1/speed
    tail -n 10 /tmp/gb-test.log

Ctrl+] 断开客户端，保留 Shell 和前台状态。Ctrl+C 中断当前命令。每次仅允许一个客户端。
UART 仍能独立查看启动输出。PCIe RC 接板上的 USB 控制器，当前没有用主机 PCIe EP 做终端。

## 启动和故障检查

- uvhs/run_f0.tcl 在 DDR 和两个 hart 的 PMA 检查通过后启动 General Bus 服务。使用 build/gbus-server.pid 和本次运行专属的 build/gbus-ipc-<PID>，避免旧工程取走命令。
- Linux 的 /init 创建独立 PTY，日志为 /tmp/gbus-shell.log。只有 Linux 启动后才可以用本终端。若暂时无法接入，先看串口和主机 runtime 日志，不要再次下载或占用 F0。
- 终端只访问 Boot RAM 中 0x10008000 至 0x1000ffff，启动代码与两核同步标志位于更低地址。
- 测试命令 sh /opt/oai/test-ip.sh 需要已有的本地 RFsim 进程。首次启动用 sh /opt/oai/run-rfsim-local.sh，已有进程时不要重复启动。该脚本只做无核心网的 PHY 测试。/tmp/gb-test.log 为本次后台复测日志，重新启动后清空。

## 将来切换到核心网

原有 General Bus PPP 与交互终端互斥。切换前应先结束本地 RFsim 并退出终端。新启动的系统会在 /tmp 挂载 tmpfs，在本工程目录执行 python3 software/prepare_gbus_ppp.py 可以通过空闲的终端补入并校验三份 PPP 脚本。此步骤不会建立网络，也不会自动启动 SA。PPP 启动后改用 software/gbus_network/connect_ssh.sh （相对于 airan_soc 根目录）并另行部署 SA 配置。
