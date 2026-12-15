source {/home/suat/nexst-uvhs2/airan_soc/profiles/linux_vendor_ddr/uvhs/timing.tcl}
create_clock -name pcie_ref_clk -period 10 [get_ports -rtl [format {%s.pcie_refclk_clk_p} $::airan_platform_top]]
