#!/bin/bash
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
smp=$p/../linux_smp
single=$p/../linux_pcie_rc
soc=$(cd "$p/../.." && pwd)
out=$p/build/boot
mkdir -p "$out"
sed -e 's/0x305fffff/0x287fffff/g' \
    -e '/^publish_release:$/a\ li s1, 11\n airan_init_rc_bdf' \
    "$smp/software/start_smp.S" > "$out/start_smp.S"
test "$(grep -c '0x287fffff' "$out/start_smp.S")" = 2
tc=$soc/software/oai_rfsim/cross-tools/bin/riscv64-conda-linux-gnu
"$tc-gcc" -nostdlib -nostartfiles -static -march=rv64ima_zicsr_zifencei -mabi=lp64 \
    -Wl,--build-id=none,-T,"$smp/software/boot.ld" -include "$single/software/init-rc-bdf.inc" "$out/start_smp.S" -o "$out/boot-smp.elf"
"$tc-objcopy" -O binary "$out/boot-smp.elf" "$p/build/boot-smp.bin"
"$tc-objdump" -d "$out/boot-smp.elf" > "$out/boot-smp.dis"
sed 's/0x305fffff/0x287fffff/g' "$smp/tests/test_boot_binary.py" > "$p/tests/test_boot_binary.py"
python3 "$p/tests/test_boot_binary.py" -v
python3 - "$out" "$smp" "$single" <<'PY'
from hashlib import sha256
from pathlib import Path
import json
import shutil
import sys

out, smp, single = map(Path, sys.argv[1:])
dts = (smp / "software/airan-smp.dts").read_text()
start = dts.index("\n reserved-memory {")
end = dts.index("\n soc {", start)
dts = dts[:start] + dts[end:]
old_initrd = "  linux,initrd-start = <0 0x90000000>; linux,initrd-end = <0 0x90b82fb5>;\n"
assert dts.count(old_initrd) == 1
dts = dts.replace(old_initrd, "", 1)
dts = dts.replace("XiangShan MinimalMatrixConfig two-hart offline candidate",
                  "XiangShan MinimalMatrixConfig two-hart F0 PCIe RC")
dtsi = (single / "software/pcie-rc.dtsi").read_text()
(out / "airan.dts").write_text(dts + "\n" + dtsi)
shutil.copyfile(smp / "build/boot_bundle/fw_jump.bin", out / "fw_jump.bin")
shutil.copyfile(out.parent / "linux/arch/riscv/boot/Image", out / "Image")
PY
/home/suat/vivado-2024-2/Vivado/2024.2/bin/dtc -I dts -O dtb -o "$out/airan.dtb" "$out/airan.dts"
python3 - "$out" <<'PY'
from hashlib import sha256
from pathlib import Path
import json
import sys

out = Path(sys.argv[1])
items = [
    (out.parent / "boot-smp.bin", "bootram.bin", 0x10000000, 0x10000, "control"),
    (out / "fw_jump.bin", "fw_jump.bin", 0x80000000, 0x200000, "loader"),
    (out / "Image", "Image", 0x80200000, 0x7e00000, "loader"),
    (out / "airan.dtb", "airan.dtb", 0x88000000, 0x10000, "loader"),
]
records = []
for path, name, address, limit, target in items:
    data = path.read_bytes()
    if not 0 < len(data) <= (0x7e00 if target == "control" else limit):
        raise ValueError(f"{name} exceeds its reserved range")
    size = limit if target == "control" else (len(data) + 31) & ~31
    image = name + ".dma.bin"
    payload = data.ljust(size, b"\0")
    (out / image).write_bytes(payload)
    records.append(dict(file=image, target=target, address=hex(address),
                        size=size, sha256=sha256(payload).hexdigest()))
(out / "bundle.json").write_text(json.dumps(records, indent=2) + "\n")
print("SMP_DIRECT_RC_BOOT_BUNDLE_READY")
PY
