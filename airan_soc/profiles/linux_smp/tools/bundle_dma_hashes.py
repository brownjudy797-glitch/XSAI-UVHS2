"""Check the dual-core DMA images and return their digests for Tcl."""
import hashlib
import json
from pathlib import Path

bundle = Path(__file__).resolve().parents[1] / "build/boot_bundle"
manifest = json.loads((bundle / "bundle.json").read_text())
expected = {
    "bootram_64k.bin": ("control", "0x0"),
    "fw_jump.bin": ("ddr", "0x80000000"),
    "Image": ("ddr", "0x80200000"),
    "airan.dtb": ("ddr", "0x88000000"),
    "initrd.cpio.gz": ("ddr", "0x90000000"),
}
if manifest["hart_ids"] != [0, 1] or manifest["kernel_embedded_smp_verified"] is not True:
    raise SystemExit("Expected verified dual-core Linux bundle")
digests = {}
for image in manifest["artifacts"]:
    name = image["file"]
    if name not in expected or (image["host_interface"], image["host_offset"]) != expected[name]:
        raise SystemExit(f"Unexpected DMA image or offset: {name}")
    filename = name + ".dma.bin"
    if image["dma_file"] != filename or filename in digests:
        raise SystemExit(f"Unexpected or repeated DMA filename: {filename}")
    data = (bundle / filename).read_bytes()
    sha256 = hashlib.sha256(data).hexdigest()
    if sha256 != image["dma_sha256"] or len(data) != image["dma_size"] or not data or len(data) % 32:
        raise SystemExit(f"Corrupt or misaligned DMA image: {filename}")
    if filename == "bootram_64k.bin.dma.bin" and (len(data) != 65536 or any(data[0x7e00:])):
        raise SystemExit("Boot RAM image must clear stale startup state")
    digests[filename] = sha256
if len(digests) != len(expected):
    raise SystemExit("Incomplete dual-core Linux bundle")
print(" ".join(f"{filename} {sha256}" for filename, sha256 in digests.items()))
