"""Offline checks only. No FPGA tools, network, or device access."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parent
soc = root / "airan_soc"
profile = Path("profiles/linux_smp_pcie_rc_llcfix")
p = soc / profile


def require(condition, what):
    if not condition:
        raise SystemExit("FAIL " + str(what))


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def run(script):
    subprocess.run([sys.executable, "-B", str(script)], cwd=script.parent.parent, check=True)


report = load(p / "build/routed_signoff.json")
require(report["timing_pass"] and report["failing_endpoints"] == [0, 0, 0], "saved timing")
require(report["expected_design"] == "airan_smp_pcie_rc_hgcp11", "design identity")
release = (root / "evidence/release.txt").read_text().split()[-1]
site = (root / "evidence/site-files.sha256").read_text().splitlines()
hashes = {line.split("  ", 1)[1]: line[:64] for line in site}
base = "/home/suat/nexst-uvhs2/"
require(hashes[report["pdi"][len(base):]] == release, "PDI manifest")
bundle = load(p / "build/boot/bundle.json")
require(len(bundle) == 4, "boot manifest")
for spec in bundle:
    key = str((p / "build/boot" / spec["file"]).relative_to(root).as_posix())
    require(hashes[key] == spec["sha256"], key)
config = (p / "build/linux/.config").read_text().splitlines()
for flag in ("SMP=y", "NR_CPUS=2", "USB_XHCI_PCI=y", "PCIE_XILINX_DMA_PL=y", "DMA_RESTRICTED_POOL=y"):
    require("CONFIG_" + flag in config, flag)
plan = load(next((soc / "experiments/runs/bringup-2c").glob("*/generation-request.json")))
identity = plan["plan"]["identity"]
require({"CONFIG=MinimalMatrixConfig", "NUM_CORES=2", "LLC=ZhuJiang"} <= set(plan["argv"]), "CPU")
require(digest(root / "generator/generator.patch") in json.dumps(identity), "generator patch")
llc = load(p / "tests/llc/sources.json")
require(len(llc) == 5, "LLC template count")
for name, data in llc.items():
    require(digest(p / "rtl/llc" / name) == data["candidate_sha256"], name)
    require(hashes[data["source"][len(base):]] == data["source_sha256"], name + " original")
with TemporaryDirectory() as tmp:
    clone = Path(tmp) / "airan_soc"
    for sub in (profile / "fpga", Path("profiles/linux_pcie_rc/build/rtl"), Path("profiles/linux_smp/rtl")):
        shutil.copytree(soc / sub, clone / sub)
    run(clone / profile / "fpga/prepare_rtl.py")
    generated = clone / profile / "build/rtl"
    names = {f.name for f in generated.glob("*.v")}
    require(len(names) == 5 and names == {f.name for f in (p / "build/rtl").glob("*.v")}, "wrapper set")
    for name in names:
        require(digest(generated / name) == digest(p / "build/rtl" / name), name)
run(p / "tests/test_boot_binary.py")
print("DUAL_RC_SNAPSHOT_PASS (offline, binary payload hashes checked against saved manifests only)")
