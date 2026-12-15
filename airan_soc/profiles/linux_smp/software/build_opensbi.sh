#!/bin/bash
# Builds firmware in this isolated profile; never runs FPGA tools or hardware.
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
s=/home/suat/nexst-uvhs2/airan_soc
base=$s/profiles/linux_vendor_ddr/software/linux_boot
tc=/home/suat/.local/opt/riscv-gcc9/usr
export PATH="$tc/bin:$PATH"
export LD_LIBRARY_PATH="$base/toolchain/usr/lib/x86_64-linux-gnu:$tc/../lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
make -C /home/suat/nexst/kmh/software/opensbi O="$p/build/opensbi" CROSS_COMPILE="$tc/bin/riscv64-unknown-elf-" CC="$base/toolchain/bin/riscv64-airan-gcc" PLATFORM=generic PLATFORM_RISCV_ISA=rv64imafdc PLATFORM_RISCV_ABI=lp64d FW_TEXT_START=0x80000000 FW_JUMP=y FW_DYNAMIC=n FW_PAYLOAD=n FW_JUMP_ADDR=0x80200000 FW_JUMP_FDT_ADDR=0x88000000 -j2
python3 - "$p" <<'PY'
from pathlib import Path
import json,sys,shutil
p=Path(sys.argv[1]);v=json.loads((p/'software/opensbi-config.json').read_text());cfg=(p/'build/opensbi/platform/generic/kconfig/.config').read_text()
for c in v['required_config']: assert c in cfg.splitlines(),c
src=p/'build/opensbi/platform/generic/firmware'
for f in ['fw_jump.bin','fw_jump.elf']:shutil.copy2(src/f,p/'build'/f)
assert (p/'build/fw_jump.bin').stat().st_size<0x200000
print('DUAL_CORE_OPENSBI_FIRMWARE_BUILT_CONFIG_VERIFIED_NOT_BOOT_TESTED')
PY
