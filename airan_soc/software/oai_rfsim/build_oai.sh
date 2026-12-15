#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
r=$PWD
export PATH="$r/host-tools/bin:$PATH"
export QEMU_LD_PREFIX="$r/targetroot"
bash "$r/configure_oai.sh"
cmake --build "$r/build-rv64" --parallel "${OAI_BUILD_JOBS:-12}" --target nr-softmodem nr-uesoftmodem rfsimulator params_libconfig params_yaml
"$r/cross-tools/bin/riscv64-conda-linux-gnu-gcc" --sysroot="$r/targetroot" -isystem "$r/targetroot/usr/include/riscv64-linux-gnu" -march=rv64gc -mabi=lp64d -O2 "$r/rfsim_exec.c" -o "$r/rfsim-exec"
"$r/cross-tools/bin/riscv64-conda-linux-gnu-gcc" --sysroot="$r/targetroot" -isystem "$r/targetroot/usr/include/riscv64-linux-gnu" -march=rv64gc -mabi=lp64d -O2 -Wall "$r/ip_probe.c" -o "$r/ip-probe"
python3 "$r/package_runtime.py"
