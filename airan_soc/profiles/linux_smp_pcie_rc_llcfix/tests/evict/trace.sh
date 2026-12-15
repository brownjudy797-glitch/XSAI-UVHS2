#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
t=$PWD/../../software/oai_rfsim/host-tools
v=$PWD/../linux_smp/sim/tools/verilator-5.032
export LD_LIBRARY_PATH=$t/lib
cd build/evict/obj
python3 - <<'PY'
from pathlib import Path
src=Path('Vtb_smp_real__main.cpp').read_text()
src=src.replace('#include "verilated.h"','#include "verilated.h"\n#include "Vtb_smp_real___024root.h"\n#include "Vtb_smp_real_XSTile.h"')
src=src.replace('        // Advance time', '''
        static int stop=5000;
        auto r=topp->rootp;
        if(r->tb_smp_real__DOT__tick>=stop) {
            fprintf(stderr,"cycle=%d boot_reads=%u addr=%08x",stop,r->tb_smp_real__DOT__peripheral_model__DOT__read_count,r->tb_smp_real__DOT__peripheral_model__DOT__raddr);
            for(auto a: {r->__PVT__tb_smp_real__DOT__dut__DOT__xstop__DOT__core_with_l2,r->__PVT__tb_smp_real__DOT__dut__DOT__xstop__DOT__core_with_l2_1}){
                fprintf(stderr," instret=%lu pc=%lx",a->__PVT__core__DOT__backend__DOT__inner_intExuBlock__DOT__exus_7__DOT__csr__DOT__csrMod__DOT__minstret__DOT__reg_ALL,
                a->__PVT__core__DOT__frontend__DOT__inner_bpu__DOT__s0_pc_reg_dup_0);
            }
            fprintf(stderr,"\\n");
            stop+=5000;
            if(stop>70000) return 0;
        }
        // Advance time''')
Path('trace.cpp').write_text(src)
PY
"$t/bin/x86_64-conda-linux-gnu-g++" -I. -I"$v/include" -I"$v/include/vltstd" -DVM_TIMING=1 -DVL_TIME_CONTEXT -fcoroutines -O1 trace.cpp verilated.o verilated_timing.o verilated_threads.o Vtb_smp_real__ALL.a -pthread -latomic -o trace
cd ..
ulimit -c 0
./obj/trace
