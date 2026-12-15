"""Check the SMP runtime image without accessing the board."""
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
WORKSPACE = "hw_smp.dat"
F0 = ROOT / WORKSPACE / "Compile/PnR/B0/F0"
NATIVE = F0 / "vivado/Rundir/Strategy_uv_default_balance_med"


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def read_json(name):
    path = ROOT / "build" / name
    require(path.is_file(), f"Missing {path}; wait for the SMP build to finish")
    return json.loads(path.read_text())


def main():
    signoff = read_json("routed_signoff.json")
    require(
        signoff["workspace"] == WORKSPACE
        and signoff["expected_design"] == "airan_smp_2h_f0"
        and signoff["timing_pass"] is True
        and not any(signoff["failing_endpoints"])
        and min(signoff[key] for key in ("WNS_ns", "WHS_ns", "WPWS_ns")) >= 0,
        "SMP timing signoff failed",
    )
    coverage = read_json("native_timing_coverage.json")
    require(
        coverage["active_unconstrained_endpoints"] == 0
        and coverage["constraints_relaxed"] is False,
        "SMP timing coverage check failed",
    )
    pdi = NATIVE / "bitstream/pnr.pdi"
    alias = F0 / "MOD_b0_f0.bin"
    require(
        pdi.is_file()
        and pdi.stat().st_size > 1_000_000
        and Path(signoff["pdi"]).resolve() == pdi.resolve()
        and alias.is_file()
        and alias.samefile(pdi),
        "Committed F0 image differs from the signed PDI",
    )
    log = (NATIVE / "Log/pnr_vivado.log").read_text()
    require(
        re.search(r"DDR_CALIBRATION_FIRMWARE_VERIFIED RAMS=32 PHY_SITES=24 PATCHED=(?:0|14)\b", log)
        and "DDR_CALIBRATION_ELF_ASSOCIATIONS_REMOVED" in log
        and "write_device_image" in log
        and not re.search(r"^ERROR:", log, re.M),
        "DDR calibration firmware or native image generation check failed",
    )
    digest = hashlib.sha256()
    with pdi.open("rb") as image:
        for chunk in iter(lambda: image.read(1024 * 1024), b""):
            digest.update(chunk)
    print(f"AIRAN_SMP_F0_IMAGE_VERIFIED sha256={digest.hexdigest()} path={pdi}")


if __name__ == "__main__":
    main()
