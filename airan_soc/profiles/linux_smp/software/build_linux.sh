#!/bin/bash
# Software kernel build only; never runs any FPGA tool.
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
s=/home/suat/nexst-uvhs2/airan_soc
base=$s/profiles/linux_vendor_ddr/software/linux_boot
k=/home/suat/nexst/work_farm/software/linux
tc=/home/suat/.local/opt/riscv-gcc9/usr
export LD_LIBRARY_PATH="$base/toolchain/usr/lib/x86_64-linux-gnu:$tc/../lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
[ -f "$p/build/linux/.config" ] || { echo 'Prepare isolated SMP config first'; exit 1; }
grep -qx 'CONFIG_SMP=y' "$p/build/linux/.config"
grep -qx 'CONFIG_NR_CPUS=2' "$p/build/linux/.config"
nice -n 10 make -C "$k" O="$p/build/linux" ARCH=riscv CROSS_COMPILE="$tc/bin/riscv64-unknown-elf-" CC="$base/toolchain/bin/riscv64-airan-gcc" LD="$base/toolchain/usr/bin/riscv64-linux-gnu-ld" -j4 Image
cp "$p/build/linux/arch/riscv/boot/Image" "$p/build/Image"
echo DUAL_CORE_LINUX_SMP_IMAGE_BUILT_NOT_BOOT_TESTED
