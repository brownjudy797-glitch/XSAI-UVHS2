# Actual separately-synthesized IPs only; CPU RTL remains outside blackboxes.
set airan_soc_root [file normalize [file join [file dirname [info script]] .. .. ..]]
puts [exec python3 [file normalize [file join [file dirname [info script]] .. tools verify_profile_artifacts.py]]]
set gbus_dir [file join $airan_soc_root build general_bus_axi4_60 uvw_general_bus]
set_blackbox -module uvw_general_bus -source_file [file join $gbus_dir uvw_general_bus.dcp] -clock_enable_pairs {dut_axi_aclk dut_axi_aclk_en 1}
read_verilog [file join $gbus_dir uvw_general_bus_Stub.v]
foreach name {airan_host_adapter_bd airan_peripherals_bd airan_ddr_backend} {
    set dir [file join $airan_soc_root build platform_dcps $name]
    if {$name eq "airan_ddr_backend"} {set dir [file normalize [file join [file dirname [info script]] .. build ip]]}
    set_blackbox -module $name -source_file [file join $dir ${name}.dcp]
    read_verilog [file join $dir ${name}_Stub.v]
}
# DCP zip contents were checked for native XDC, not replaced by guessed DQ delays.
# This flag records DCP import; actual timing/IO signoff remains a backend check.
set ::airan_ddr_ip_constraints_imported 1
source [file join $airan_soc_root platform ddr_phy_port_bindings.tcl]
