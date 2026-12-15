#!/bin/bash
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
x=/home/suat/nexst-uvhs2/airan_soc/software/oai_rfsim/cross-tools/bin/riscv64-conda-linux-gnu
"$x-gcc" -nostdlib -nostartfiles -static -march=rv64ima_zicsr_zifencei -mabi=lp64 -Wl,--build-id=none,-T,"$p/software/boot.ld" "$p/software/start_smp.S" -o "$p/build/boot-smp.elf"
"$x-objcopy" -O binary "$p/build/boot-smp.elf" "$p/build/boot-smp.bin"
"$x-objdump" -d "$p/build/boot-smp.elf" > "$p/build/boot-smp.dis"
python3 - "$p" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1]);b=(p/'build/boot-smp.bin').read_bytes();assert len(b)<0x7e00;(p/'build/bootram-smp-64k.bin').write_bytes(b+bytes(65536-len(b)))
PY
python3 "$p/tests/test_boot_binary.py" -v
