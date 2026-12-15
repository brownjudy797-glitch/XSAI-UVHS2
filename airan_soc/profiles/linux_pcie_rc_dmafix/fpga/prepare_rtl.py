"""Extend the existing F0 Linux top without cloning its CPU or DDR implementation."""
from pathlib import Path
import re

profile = Path(__file__).resolve().parents[1]
base = profile.parent / "linux_vendor_ddr" / "rtl"
output = profile / "build" / "rtl"
output.mkdir(parents=True, exist_ok=True)
modules = {
    "airan_linux_board_top": "airan_pcie_rc_board_top",
    "airan_linux_gbus_top": "airan_pcie_rc_gbus_top",
    "airan_linux_system_top": "airan_pcie_rc_system_top",
    "airan_uvhs2_top": "airan_pcie_rc_cpu_top",
}
ports = {
    "pcie_refclk_clk_p": ("input", 1),
    "pcie_refclk_clk_n": ("input", 1),
    "pcie_mgt_grx_p": ("input", 4),
    "pcie_mgt_grx_n": ("input", 4),
    "pcie_mgt_gtx_p": ("output", 4),
    "pcie_mgt_gtx_n": ("output", 4),
}


def replace_once(text, before, after):
    if text.count(before) != 1:
        raise ValueError(f"Unexpected baseline interface for {before!r}")
    return text.replace(before, after, 1)


def declaration(name, direction, width):
    value_range = f"[{width - 1}:0] " if width > 1 else ""
    return f"    {direction} wire {value_range}{name},\n"


bindings = "".join(f"        .{name}({name}),\n" for name in ports)
for old, new in modules.items():
    source = (base / f"{old}.v").read_text()
    for name, mapped in modules.items():
        source = re.sub(rf"\b{name}\b", mapped, source)
    prefix = f"module {new} (\n"
    extra = "".join(declaration(name, *kind) for name, kind in ports.items())
    if old == "airan_linux_board_top":
        extra += declaration("pcie_perst_b", "output", 1)
        source = replace_once(
            source, "    airan_pcie_rc_gbus_top u_platform (\n",
            "    airan_rc_perst u_perst (\n"
            "        .clk(i_clk), .resetn(status_o_ctrl_aresetn), .perst_n(pcie_perst_b)\n"
            "    );\n"
            "    airan_pcie_rc_gbus_top u_platform (\n" + bindings,
        )
    elif old == "airan_uvhs2_top":
        marker = "    airan_peripherals_bd u_peripherals (\n"
        source = replace_once(
            source, marker,
            "    wire rc_misc_irq, rc_msi0_irq, rc_msi1_irq;\n"
            "    (* ASYNC_REG = \"TRUE\" *) reg [2:0] rc_irq_meta, rc_irq_sync;\n"
            "    always @(posedge i_clk) begin\n"
            "        if (!o_data_aresetn) begin\n"
            "            rc_irq_meta <= 3'b000;\n"
            "            rc_irq_sync <= 3'b000;\n"
            "        end else begin\n"
            "            rc_irq_meta <= {rc_msi1_irq, rc_msi0_irq, rc_misc_irq};\n"
            "            rc_irq_sync <= rc_irq_meta;\n"
            "        end\n"
            "    end\n"
            "    airan_peripherals_bd_wrapper u_peripherals (\n" + bindings
            + "        .rc_misc_irq(rc_misc_irq),\n"
              "        .rc_msi0_irq(rc_msi0_irq),\n"
              "        .rc_msi1_irq(rc_msi1_irq),\n",
        )
        source = replace_once(source, "(32'b0),\n        .ext_intrs", "({29'b0, rc_irq_sync}),\n        .ext_intrs")
    else:
        child = {
            "airan_linux_gbus_top": "airan_pcie_rc_system_top u_system",
            "airan_linux_system_top": "airan_pcie_rc_cpu_top u_soc",
        }[old]
        instance = f"    {child} (\n"
        source = replace_once(source, instance, instance + bindings)
    source = replace_once(source, prefix, prefix + extra)
    (output / f"{new}.v").write_text(source)
