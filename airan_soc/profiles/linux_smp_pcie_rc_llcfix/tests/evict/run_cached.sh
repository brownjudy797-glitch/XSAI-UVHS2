#!/bin/bash
# Keep PMA/barrier in boot RAM; execute the comparison loop from simulated DRAM.
set -euo pipefail
cd "$(dirname "$0")/../.."
cross=$PWD/../../software/oai_rfsim/cross-tools/bin/riscv64-conda-linux-gnu-
mkdir -p build/evict/cached
cd build/evict/cached
python3 - <<'PY'
from pathlib import Path
pre,body=Path('../stress.S').read_text().split('enter_sbi:')
Path('entry.S').write_text(pre+'enter_sbi:\n li t0, 0x80200000\n jr t0\ntrap:\n'+body.split('\ntrap:\n')[1])
Path('payload.S').write_text('.option norvc\n.option norelax\n.section .text.init,"ax"\n.globl _start\n_start:\n'+body)
PY
for i in entry payload; do
   addr=0x10000000; if [ "$i" = payload ]; then addr=0x80200000; fi
   sed "s/0x10000000/$addr/" ../link.ld > "$i.ld"
   "$cross"gcc -march=rv64ima_zicsr_zifencei -mabi=lp64 -nostdlib -static -Wl,--build-id=none -T "$i.ld" "$i.S" -o "$i.elf"
   "$cross"objcopy -O binary "$i.elf" "$i.bin"
done
python3 - <<'PY'
from pathlib import Path
for n,w,sz,out,tag in [('entry.bin',8,65536,'boot64.mem',''),('payload.bin',32,4096,'payload256.mem','@10000\n')]:
 b=Path(n).read_bytes()
 assert 0<len(b)<sz
 b=b.ljust(sz,b'\0')
 Path(out).write_text(tag+''.join(b[i:i+w][::-1].hex()+'\n' for i in range(0,len(b),w)))
PY
ulimit -c 0
timeout 1800 ../obj/Vtb_smp_real |tee result.log
grep -qx DUAL_EVICTION_AXI_WRITEBACK_PASS result.log
