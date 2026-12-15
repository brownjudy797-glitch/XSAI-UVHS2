source {/home/suat/nexst-uvhs2/airan_soc/profiles/linux_vendor_ddr/uvhs/set_partition.tcl}
assign_pin pcie_perst_b -connector b0.F0_HGCP11 -index 10 -attribute {IOSTANDARD:LVCMOS33}
assign_pin pcie_refclk_clk_p -connector b0.F0_BOARD_CLK0 -index 76
assign_pin pcie_refclk_clk_n -connector b0.F0_BOARD_CLK0 -index 77
foreach {kind indices} {
    grx_p {1 4 13 16}
    grx_n {2 5 14 17}
    gtx_p {20 23 32 35}
    gtx_n {21 24 33 36}
} {
    set lane 0
    foreach index $indices {
        assign_pin [format {pcie_mgt_%s[%d]} $kind $lane] -connector b0.F0_HGCP11 -index $index
        incr lane
    }
}
