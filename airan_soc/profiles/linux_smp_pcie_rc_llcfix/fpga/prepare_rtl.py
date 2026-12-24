"""Use the shared F0 RC/GBus shell with the existing two-hart CPU and DDR subsystem."""
from pathlib import Path
import re

profile = Path(__file__).resolve().parents[1]
single = profile.parent / "linux_pcie_rc"
smp = profile.parent / "linux_smp"
output = profile / "build/rtl"
output.mkdir(parents=True, exist_ok=True)

def substitute(source, old, new):
    if source.count(old) != 1:
        raise ValueError(f"Unexpected RTL template near {old!r}")
    return source.replace(old, new, 1)

def read_single(name):
    return (single / "build/rtl" / (name + ".v")).read_text(encoding="utf-8")

def read_smp(name):
    return (smp / "rtl" / (name + ".v")).read_text(encoding="utf-8")

board = read_single("airan_pcie_rc_board_top")
gbus = read_single("airan_pcie_rc_gbus_top")
source = read_single("airan_pcie_rc_cpu_top")
pcie_ports = "".join(re.findall(r"(?m)^    (?:input|output) wire .*pcie_(?:refclk|mgt)_.*\n", source))
assert pcie_ports.count("\n") == 6
bindings = "".join(f"        .{name}({name}),\n" for name in re.findall(r"(pcie_\w+),", pcie_ports))
assert bindings.count("\n") == 6

system = read_smp("airan_linux_system_smp_top")
system = substitute(system, "module airan_linux_system_smp_top (\n",
                    "module airan_pcie_rc_system_top (\n" + pcie_ports)
system = substitute(system, "    airan_uvhs2_smp_top u_soc (\n",
                    "    airan_smp_pcie_rc_cpu_top u_soc (\n" + bindings)
cpu = read_smp("airan_uvhs2_smp_top")
cpu = substitute(cpu, "module airan_uvhs2_smp_top (\n",
                 "module airan_smp_pcie_rc_cpu_top (\n" + pcie_ports)
sync = source[source.index("    wire rc_misc_irq,"):source.index("    airan_peripherals_bd_wrapper u_peripherals")]
cpu = substitute(cpu, "    airan_peripherals_bd u_peripherals (\n",
                 sync + "    airan_peripherals_bd_wrapper u_peripherals (\n" + bindings
                 + "        .rc_misc_irq(rc_misc_irq),\n"
                   "        .rc_msi0_irq(rc_msi0_irq),\n"
                   "        .rc_msi1_irq(rc_msi1_irq),\n")
cpu = substitute(cpu, "    airan_smp_control u_cluster_control (\n",
                 "    airan_smp_rc_control u_cluster_control (\n"
                 "      .pcie_irq(rc_irq_sync),\n")
control = read_smp("airan_smp_control")
control = substitute(control, "module airan_smp_control (\n", "module airan_smp_rc_control (\n"
                     " input wire [2:0] pcie_irq,\n")
control = substitute(control, ".platform_irq(32'b0)", ".platform_irq({29'b0, pcie_irq})")

for name, content in {
    "airan_pcie_rc_board_top": board,
    "airan_pcie_rc_gbus_top": gbus,
    "airan_pcie_rc_system_top": system,
    "airan_smp_pcie_rc_cpu_top": cpu,
    "airan_smp_rc_control": control,
}.items():
    (output / f"{name}.v").write_bytes(content.encode("utf-8"))
