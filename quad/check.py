"""Offline checks for the four-hart handoff. Python 3.8+."""
import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parent


def check(ok, message):
    if not ok:
        raise SystemExit("FAIL " + message)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def verify():
    for line in (root / "SHA256SUMS").read_text(encoding="ascii").splitlines():
        expected, name = line.split("  ", 1)
        check(digest(root / name) == expected, name)
    dts = (root / "boot/airan.dts").read_text(encoding="utf-8")
    check(re.findall(r"cpu@(\d+)\s*\{", dts) == list("0123"), "hart IDs")
    for token in ("maxcpus=4", "dma-coherent;", "0 0x80000000 3 0x80000000", "xlnx,qdma-host-3.00"):
        check(token in dts, token)
    print("QUAD_SNAPSHOT_PASS")


def native(tmp):
    dtb = tmp / "airan.dtb"
    subprocess.run(["dtc", "-I", "dts", "-O", "dtb", "-o", dtb, root / "boot/airan.dts"], check=True)
    for line in (root / "boot/files.sha256").read_text().splitlines():
        expected, name = line.split("  ", 1)
        if name == "build/boot/airan.dtb":
            check(digest(dtb) == expected, "DTB hash")
            break
    else:
        raise SystemExit("missing DTB reference")
    exe = tmp / "ctx"
    subprocess.run(["cc", "-O2", "-Wall", "-Werror", root / "ue/ctx.c", "-o", exe], check=True)
    cases = [
        ("[NR_RRC] Received RRCSetupComplete\n[NGAP] Initial Context Setup UE 1: 0 PDU session(s)\n", False),
        ("[NR_RRC] Remove UE con", False),
        ("text\n", True),
        ("", True),
        ("[NR_RRC] Received RRCSetupComplete\n", False),
        ("[NGAP] Initial Context Setup UE 1: 1 PDU session(s)\n[NR_RRC] Remove UE context\n", False),
    ]
    for i, (line, ready) in enumerate(cases):
        with (tmp / "gnb.log").open("ab") as f:
            f.write(line.encode())
        result = subprocess.check_output([exe], cwd=tmp, text=True).splitlines()
        check(result[-1] == ("CTX_RELEASED" if ready else "CTX_WAIT"), "context case " + str(i))
    print("QUAD_DTB_AND_CTX_PASS")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--native", action="store_true", help="requires dtc and cc on Linux")
    verify()
    if parser.parse_args().native:
        with tempfile.TemporaryDirectory() as name:
            native(Path(name))
