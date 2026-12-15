from hashlib import sha256
import json
from pathlib import Path
import subprocess
import sys

profile = Path(__file__).resolve().parents[1]
build = profile / "build"
workspace = profile / "hw_smp_rc.dat"
native = workspace / "Compile/PnR/B0/F0"
report = json.loads((build / "routed_signoff.json").read_text())
assert report["workspace"] == workspace.name and report["expected_design"] == "airan_smp_pcie_rc_hgcp11"
assert report["timing_pass"] and not any(report["failing_endpoints"])
pdi = Path(report["pdi"])
alias = native / "MOD_b0_f0.bin"
assert alias.is_file() and alias.resolve() == pdi.resolve()
assert pdi.stat().st_size > 1000000
assert (workspace / "DB/Runtime").is_dir()
subprocess.run([sys.executable, build.parent / "tools/verify_offline.py"], check=True)
print("DIRECT_RC_F0_RELEASE_VERIFIED", sha256(pdi.read_bytes()).hexdigest())
