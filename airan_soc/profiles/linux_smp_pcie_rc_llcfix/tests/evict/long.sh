#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
t=$PWD/../../software/oai_rfsim/host-tools
v=$PWD/../linux_smp/sim/tools/verilator-5.032/bin/verilator
export PATH="$t/bin:$PATH" LD_LIBRARY_PATH="$t/lib"
export CXX="$t/bin/x86_64-conda-linux-gnu-g++" CC="$t/bin/x86_64-conda-linux-gnu-cc"
cd build/evict
mkdir -p long
cp boot64.mem payload256.mem long/
# Estimate ~7900 instructions x 73 cycles/instruction per hart + cache misses.
# Leave margin for cache line refills, test harness, and concurrent host jobs.
sed 's/if(tick>=250000)/if(tick>=1500000)/' tb_smp_real.sv >long/tb_smp_real.sv
sed "s|^$PWD/tb_smp_real.sv$|$PWD/long/tb_smp_real.sv|" rtl.f > long/rtl.f
cd long
"$v" --binary --timing --top-module tb_smp_real -Wno-fatal --output-split 15000 --output-split-cfuncs 500 -j 4 -CFLAGS '-O1' -f rtl.f --Mdir obj > compile.log 2>&1 || { tail -20 compile.log;exit 1; }
ulimit -c 0
timeout 7200 ./obj/Vtb_smp_real |tee result.log
grep -qx DUAL_EVICTION_AXI_WRITEBACK_PASS result.log
