#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
q=$(realpath ../..)
t=$(realpath "$q/../../software/oai_rfsim/host-tools")
v="$q/../linux_smp/sim/tools/verilator-5.032/bin/verilator"
mode=$1
case "$mode" in original|patched|elab) ;; *) exit 1;; esac
mkdir -p "$q/build/llc/$mode"
tmp="$q/build/llc/$mode"
while read -r src; do
  mod=$(basename "$src" .sv)
  case "$mode" in
   original) file=$src;;
   patched) file=$(grep -F "/$mod.sv" "$q/filelists/soc.f" | grep -E "/$mod\.sv$");;
   elab) file="$q/hw_smp_rc.dat/Synthesis/Static_elab/Src/$mod.v";;
  esac
  test -f "$file" || { echo "Missing $file" >&2; exit 1; }
  echo "$file"
done < original.f > "$tmp/rtl.f"
export PATH="$t/bin:$PATH" LD_LIBRARY_PATH="$t/lib"
export CXX="$t/bin/x86_64-conda-linux-gnu-g++" CC="$t/bin/x86_64-conda-linux-gnu-cc"
"$v" --binary --timing -j 4 --top-module matrix -Wno-fatal -Wno-WIDTH -Wno-TIMESCALEMOD -DSYNTHESIS --Mdir "$tmp/obj" -f "$tmp/rtl.f" matrix.sv > "$tmp/build.log" 2>&1 || { tail -25 "$tmp/build.log"; exit 1; }
"$tmp/obj/Vmatrix" | tee "$tmp/results.log"
errors=0
if [ "$mode" = original ]; then errors=319; fi
for name in LLC_data LLC_meta LLC_tag SF_meta SF_tag; do
  grep -qx "MATRIX $name reads=319 errors=$errors" "$tmp/results.log"
done
echo "LLC_EXPECTED_RESULT $mode errors_per_group=$errors"
