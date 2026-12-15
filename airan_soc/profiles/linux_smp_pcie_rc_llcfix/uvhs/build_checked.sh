#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
exec 9>build/smp-rc-backend.lock
flock -n 9 || exit 2
phase=preflight
trap 'rc=$?; echo "$(date -Is) phase=$phase exit=$rc" | tee build/build.result' EXIT
mark() { phase=$1; echo "$(date -Is) $phase" | tee build/phase; }
test ! -e hw_smp_rc.dat
python3 tools/apply_llc.py
python3 tools/verify_offline.py
python3 tests/test_boot_binary.py
grep -qx 'LLC_EXPECTED_RESULT patched errors_per_group=0' logs/matrix-patched.log
grep -qx 'LLC_EXPECTED_RESULT original errors_per_group=319' logs/matrix-original.log
mark frontend
uvhs2_shell -batch -script uvhs/frontend.tcl -log logs/uvhs-frontend.log > logs/uvhs-frontend-console.log 2>&1
grep -qx AIRAN_UVHS_FRONTEND_PASS logs/uvhs-frontend-console.log
mark verify_elaborated
python3 tools/apply_llc.py
bash tests/llc/run.sh elab | tee logs/matrix-elab.log
cmp hw_smp_rc.dat/Synthesis/Dcp/airan_peripherals_bd_wrapper/airan_peripherals_bd_wrapper.dcp ../linux_pcie_rc_dmafix/build/airan_peripherals_bd_wrapper.dcp
python3 tools/verify_offline.py
mark backend
uvhs2_shell -batch -script uvhs/backend.tcl -log logs/uvhs-backend.log > logs/uvhs-backend-console.log 2>&1
grep -qx AIRAN_UVHS_BACKEND_PASS logs/uvhs-backend-console.log
mark verify_release
python3 tools/verify_release.py
mark signed_no_download
