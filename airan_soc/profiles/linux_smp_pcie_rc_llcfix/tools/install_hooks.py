"""Install the RC timing hooks in a freshly generated native F0 run."""

from pathlib import Path
import os
import shutil
import sys
import time

profile = Path(__file__).resolve().parents[1]
workspace = sys.argv[1] if len(sys.argv) > 1 else "hw_smp_rc.dat"
assert workspace == "hw_smp_rc.dat"
fpga = profile / workspace / "Compile/PnR/B0/F0"
strategy = fpga / "vivado/Rundir/Strategy_uv_default_balance_med"
compile_script = strategy / "compile.tcl"
started = time.time_ns()
deadline = time.monotonic() + 600

while time.monotonic() < deadline:
    if compile_script.is_symlink() and compile_script.lstat().st_ctime_ns >= started:
        break
    time.sleep(0.2)
else:
    raise RuntimeError("No freshly generated F0 PnR scripts")

shutil.copyfile(profile / "uvhs/native_post_route.tcl", fpga / "after_route.tcl")
placement_hook = fpga / "before_place.tcl"
existing = placement_hook.read_text() if placement_hook.exists() else ""
source = "source {" + str(profile / "uvhs/native_pre_place.tcl") + "}"
if source not in existing:
    pending = placement_hook.with_suffix(".tcl.tmp")
    pending.write_text(existing + "\n" + source + "\n")
    os.replace(pending, placement_hook)
print("AIRAN_DIAG_NATIVE_HOOKS_INSTALLED", flush=True)
