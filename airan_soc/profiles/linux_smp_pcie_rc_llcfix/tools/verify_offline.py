"""Check the compiled two-hart boot bundle against the reused F0 RC aperture."""
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

profile = Path(__file__).resolve().parents[1]
single = profile.parent / "linux_pcie_rc"
smp = profile.parent / "linux_smp"
sys.path.insert(0, str(smp / "tools"))
from dtb import cells, read_dtb, strings

boot = profile / "build/boot"
dt = read_dtb(boot / "airan.dtb")
assert all(cells(dt[f"/cpus/cpu@{hart}"]["reg"]) == [hart] for hart in (0, 1))
assert len(cells(dt["/soc/interrupt-controller@3c000000"]["interrupts-extended"])) == 8
assert "linux,initrd-start" not in dt["/chosen"]
pci = dt["/soc/pcie@60000000"]
assert strings(pci["compatible"]) == ["xlnx,qdma-host-3.00"]
assert cells(pci["interrupts"]) == [33, 34, 35]
assert cells(pci["reg"]) == [0,0x60000000,0,0x10000000,0,0x78000000,0,0x4000]
assert strings(pci["reg-names"]) == ["cfg", "breg"]
assert cells(pci["ranges"]) == [0x02000000,0,0x00400000,0,0x70400000,0,0x07c00000]
assert cells(pci["dma-ranges"]) == [0x02000000,0,0xa0000000,0,0xa0000000,0,0x04000000]
pool = dt["/reserved-memory/dma-pool@a0000000"]
assert "restricted-dma-pool" in strings(pool["compatible"])
assert cells(pool["reg"]) == [0,0xa0000000,0,0x04000000]
assert pci["memory-region"] == pool["phandle"]
assert "dma-noncoherent" in pci and "dma-coherent" not in pci
assert "no-map" not in pool

records = json.loads((boot / "bundle.json").read_text())
expected = {"bootram.bin.dma.bin": ("control", 0x10000000),
            "fw_jump.bin.dma.bin": ("loader", 0x80000000),
            "Image.dma.bin": ("loader", 0x80200000),
            "airan.dtb.dma.bin": ("loader", 0x88000000)}
assert len(records) == len(expected)
for record in records:
    role, address = expected.pop(record["file"])
    payload = (boot / record["file"]).read_bytes()
    assert (record["target"], int(record["address"], 0)) == (role,address)
    assert sha256(payload).hexdigest() == record["sha256"]
    assert len(payload) == record["size"] and 0 < len(payload) and len(payload) % 32 == 0
assert not expected
assert (boot/"fw_jump.bin").read_bytes() == (smp/"build/boot_bundle/fw_jump.bin").read_bytes()

config = (profile / "build/linux/.config").read_text().splitlines()
for entry in ("CONFIG_SMP=y", "CONFIG_NR_CPUS=2", "CONFIG_PCI=y", "CONFIG_PCI_MSI=y",
              "CONFIG_PCIE_XILINX_DMA_PL=y", "CONFIG_USB_XHCI_HCD=y",
              "CONFIG_USB_XHCI_PCI=y", "CONFIG_DMA_RESTRICTED_POOL=y"):
    assert entry in config
assert "CONFIG_USBIP_VHCI_HCD=y" not in config

rc_build = Path((single / "build/rc-inbound32-current").read_text().strip()).resolve()
assert (single / "build").resolve() in rc_build.parents, rc_build
corrected = profile.parent / "linux_pcie_rc_dmafix"
corrected_ip = corrected / "build"
wrapper = "airan_peripherals_bd_wrapper"
dcp = wrapper + ".dcp"
audited_ip = corrected_ip / dcp
imported_ip = corrected / "hw_rc.dat/Synthesis/Dcp" / wrapper / dcp
assert sha256(audited_ip.read_bytes()).digest() == sha256(imported_ip.read_bytes()).digest()
assert "DIRECT_RC_IP_VERIFIED" in (corrected / "logs/rc-ip-audit.log").read_text().splitlines()
stub_file = wrapper + "_Stub.v"
assert (rc_build / stub_file).read_bytes() == (corrected_ip / stub_file).read_bytes()
bd = next((rc_build / "project").rglob("airan_peripherals_bd.bd"))
qdma = next((rc_build / "project").rglob("airan_peripherals_bd_qdma_0_0.xci"))
parameters = json.loads(qdma.read_text())["ip_inst"]["parameters"]["component_parameters"]
for name, value in (
    ("pf0_bar0_64bit_qdma", "true"),
    ("pf0_bar0_size_qdma", "4"),
    ("pf0_bar0_scale_qdma", "Gigabytes"),
):
    assert parameters[name][0]["value"] == value, name
spaces = json.loads(bd.read_text())["design"]["addressing"]
inbound = spaces["/qdma_0"]["address_spaces"]["M_AXI_BRIDGE"]["segments"]
assert len(inbound) == 1
segment = next(iter(inbound.values()))
assert int(segment["offset"],16) == 0xa0000000 and segment["range"] == "64M"

stub = (corrected_ip / "airan_peripherals_bd_wrapper_Stub.v").read_text()
stub = re.sub(r"/\*.*?\*/", "", stub, flags=re.S)
rtl = (profile/"build/rtl/airan_smp_pcie_rc_cpu_top.v").read_text()
smplinks = rtl.split("airan_peripherals_bd_wrapper u_peripherals (",1)[1].split(");",1)[0]
connections = set(re.findall(r"\.\s*(\w+)\s*\(", smplinks))
ports = set(re.findall(r"(?m)^\s*(?:input|output|inout)\s*(?:\[[^]]+\]\s*)?(\w+)\s*;$",stub))
assert connections <= ports, connections - ports
assert {p for p in ports if p.startswith("pcie_") or p.endswith("_irq")} <= connections
print("SMP_DIRECT_RC_RTL_DTB_KERNEL_BOOT_BUNDLE_VERIFIED")
