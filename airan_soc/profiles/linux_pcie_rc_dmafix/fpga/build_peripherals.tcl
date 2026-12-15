set profile [file normalize [file join [file dirname [info script]] ..]]
set soc [file normalize [file join $profile ../..]]
set reference [file join $profile ../pcie_rc_f0/generated/run_bd_f0_gen3.tcl]
set work [file join $profile build peripherals]
set dcp_dir [file join $profile build]
if {[llength $argv] > 1} {
    set work [file normalize [lindex $argv 1]]
    set dcp_dir $work
}
file mkdir $work
cd $work
set_param general.maxThreads 4
create_project rc_peripherals $work/project -part xcvp1902-vsva6865-2MP-e-S
add_files [file join $soc rtl axi_lite_jtag_bridge.v]
update_compile_order -fileset sources_1

# Keep the known GPIO UART, boot RAM, host control and DDR fabric.
set ::airan_clock_hz 50000000
set ::airan_uart_baud 115200
set ::airan_boot_words 16384
set ::airan_uart_route pins
source [file join $soc fpga create_soc_bd.tcl]
airan_create_peripherals_bd

# Reuse the vendor-proven Gen3 support hierarchy and its connections to QDMA.
# Load just the procedure, so no PS/NoC or second DDR controller is instantiated.
set handle [open $reference r]
set source_text [read $handle]
close $handle
set begin [string first "proc create_hier_cell_qdma_0_support " $source_text]
set end [string first "proc create_root_design " $source_text]
if {$begin < 0 || $end <= $begin} {error "Unexpected Gen3 reference script layout"}
eval [string range $source_text $begin [expr {$end-1}]]
foreach {intf mode type} {pcie_refclk Slave diff_clock pcie_mgt Master gt} {
    create_bd_intf_port -mode $mode -vlnv xilinx.com:interface:${type}_rtl:1.0 $intf
}
set_property CONFIG.FREQ_HZ 100000000 [get_bd_intf_ports pcie_refclk]
create_hier_cell_qdma_0_support [current_bd_instance .] qdma_0_support
set qdma [create_bd_cell -type ip -vlnv xilinx.com:ip:qdma:5.0 qdma_0]
set marker {# Create instance: qdma_0, and set properties}
set begin [string first {set_property -dict} $source_text [string first $marker $source_text]]
set end [string first {] $qdma_0} $source_text $begin]
if {$begin < 0 || $end <= $begin} {error "Missing QDMA configuration"}
set qdma_0 $qdma
eval [string range $source_text $begin [expr {$end+[string length {] $qdma_0}]-1}]]
# A72 uses low DDR addresses. XiangShan's restricted DMA pool is above
# 2 GiB, so the QDMA master must retain address bit 31. SmartConnect
# still rejects everything outside the 64 MiB DMA pool.
set_property CONFIG.pf0_bar0_size_qdma 4 $qdma
foreach line [split $source_text "\n"] {
    if {[regexp {^  connect_bd_intf_net .*qdma_0.*qdma_0_support|^  connect_bd_intf_net .*pcie_(mgt|refclk).*qdma_0_support} $line]} {
        eval $line
    }
}
foreach signal {phy_rdy_out user_clk user_lnk_up user_reset} {
    connect_bd_net [get_bd_pins qdma_0_support/$signal] [get_bd_pins qdma_0/${signal}_sd]
}
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 rc_enable
set_property -dict {CONFIG.CONST_WIDTH 1 CONFIG.CONST_VAL 1} [get_bd_cells rc_enable]
connect_bd_net [get_bd_pins rc_enable/dout] [get_bd_pins qdma_0/soft_reset_n] \
    [get_bd_pins qdma_0_support/sys_reset] [get_bd_pins qdma_0_support/BUFG_GT_CE] \
    [get_bd_pins qdma_0_support/apb3clk]

# Single 50 MHz CPU AXI IO fabric with a second clock for the three QDMA targets.
set_property -dict {CONFIG.NUM_CLKS 2 CONFIG.NUM_MI 8} [get_bd_cells io_ic]
connect_bd_net [get_bd_pins qdma_0/axi_aclk] [get_bd_pins io_ic/aclk1]
foreach {slot target seg base size} {
    M05_AXI S_AXI_LITE/CTL0 CTL0 0x60000000 0x10000000
    M06_AXI S_AXI_BRIDGE/BAR0 BAR0 0x70000000 0x08000000
    M07_AXI S_AXI_LITE_CSR/CTL0 CTL0 0x78000000 0x00004000
} {
    set intf [file dirname $target]
    connect_bd_intf_net [get_bd_intf_pins io_ic/$slot] [get_bd_intf_pins qdma_0/$intf]
    airan_map s_axi_cpu_io qdma_0/$target $base $size
}

# Hardware aperture for the restricted SWIOTLB pool. The PCIe master cannot
# access the boot image, CPU-owned RAM or host control registers.
set_property -dict {CONFIG.NUM_CLKS 2 CONFIG.NUM_SI 6} [get_bd_cells mem_ic]
connect_bd_net [get_bd_pins qdma_0/axi_aclk] [get_bd_pins mem_ic/aclk1]
connect_bd_intf_net [get_bd_intf_pins qdma_0/M_AXI_BRIDGE] [get_bd_intf_pins mem_ic/S05_AXI]
airan_map qdma_0/M_AXI_BRIDGE m_axi_ddr/Reg 0xA0000000 0x04000000

foreach {pin port} {
    interrupt_out rc_misc_irq
    interrupt_out_msi_vec0to31 rc_msi0_irq
    interrupt_out_msi_vec32to63 rc_msi1_irq
} {
    create_bd_port -dir O $port
    connect_bd_net [get_bd_pins qdma_0/$pin] [get_bd_ports $port]
}
validate_bd_design
save_bd_design
set bd [get_files */airan_peripherals_bd.bd]
set_property synth_checkpoint_mode Hierarchical $bd
add_files -norecurse [make_wrapper -files $bd -top]
set_property top airan_peripherals_bd_wrapper [current_fileset]
update_compile_order -fileset sources_1
puts DIRECT_RC_BD_VALIDATED
if {[lindex $argv 0] eq "validate"} {exit 0}
create_ip_run $bd
set runs [get_runs -filter {IS_SYNTHESIS == 1 && NAME != synth_1}]
launch_runs $runs -jobs 4
foreach run $runs {
    wait_on_run $run
    set run_dir [get_property DIRECTORY $run]
    if {[file exists [file join $run_dir .vivado.error.rst]] ||
        ![file exists [file join $run_dir .vivado.end.rst]] ||
        ![llength [glob -nocomplain -directory $run_dir *.dcp]]} {
        error "IP synthesis did not produce a checkpoint: $run ([get_property STATUS $run])"
    }
}
synth_design -top airan_peripherals_bd_wrapper -mode out_of_context -part xcvp1902-vsva6865-2MP-e-S
write_checkpoint -force $dcp_dir/airan_peripherals_bd_wrapper.dcp
write_verilog -force -mode synth_stub $dcp_dir/airan_peripherals_bd_wrapper_Stub.v
puts DIRECT_RC_PERIPHERALS_SYNTH_PASS
exit 0
