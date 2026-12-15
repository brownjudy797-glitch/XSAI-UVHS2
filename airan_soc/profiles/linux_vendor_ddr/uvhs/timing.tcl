create_clock -name clk -per 20 [get_ports -rtl ${::airan_platform_top}.i_clk]
create_clock -name rtc_clk -per 1000 [get_ports -rtl ${::airan_platform_top}.i_rtc_clk]
# Software bit-banged TCK is a registered control bit on i_clk. Its fastest
# possible complete period is2 i_clk cycles; this is a worst-case timing envelope,
# NOT a claim that software produces a continuously divided clock.
create_generated_clock -name jtag_tck_max -master_clock [get_clocks clk] -source [get_ports -rtl ${::airan_platform_top}.i_clk] -divide_by 2 [get_pins -rtl ${::airan_platform_top}.u_platform.u_system.u_soc.u_peripherals.jtag_tck]
# Three audited single-bit UI crossings are constrained below; no AXI data
# or complete clock-domain group is excluded from timing.

source /home/suat/nexst-uvhs2/airan_soc/platform/io_timing.tcl
