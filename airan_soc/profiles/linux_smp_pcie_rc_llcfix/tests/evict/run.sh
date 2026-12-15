#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root=$PWD
python3 tests/evict/generate.py
cd build/evict
t=$root/../../software/oai_rfsim
cross=$t/cross-tools/bin/riscv64-conda-linux-gnu-
"$cross"gcc -march=rv64ima_zicsr_zifencei -mabi=lp64 -nostdlib -static -Wl,--build-id=none -T link.ld stress.S -o stress.elf
"$cross"objcopy -O binary stress.elf stress.bin
python3 - <<'PY'
from pathlib import Path
b=Path('stress.bin').read_bytes()
assert 0<len(b)<0x7000
b=b.ljust(65536,b'\0')
Path('boot64.mem').write_text(''.join(b[i:i+8][::-1].hex()+'\n' for i in range(0,len(b),8)))
Path('payload256.mem').write_text('0'*64+'\n')
PY
export PATH="$t/host-tools/bin:$PATH" LD_LIBRARY_PATH="$t/host-tools/lib"
export CXX="$t/host-tools/bin/x86_64-conda-linux-gnu-g++" CC="$t/host-tools/bin/x86_64-conda-linux-gnu-cc"
v=$root/../linux_smp/sim/tools/verilator-5.032/bin/verilator
"$v" --binary --timing --top-module tb_smp_real -Wno-fatal --output-split 15000 --output-split-cfuncs 500 -j 4 -CFLAGS '-O1' -f rtl.f --Mdir obj > compile.log 2>&1 || { tail -20 compile.log; exit 1; }
ulimit -c 0
timeout 1800 ./obj/Vtb_smp_real |tee result.log
grep -qx DUAL_EVICTION_AXI_WRITEBACK_PASS result.log
