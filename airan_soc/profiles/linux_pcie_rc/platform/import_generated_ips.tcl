set profile [file normalize [file join [file dirname [info script]] ..]]
set soc [file normalize [file join $profile ../..]]
set baseline [file join $profile ../linux_vendor_ddr]
exec python3 [file join $baseline tools verify_profile_artifacts.py]
set gbus [file join $soc build general_bus_axi4_60 uvw_general_bus]
set_blackbox -module uvw_general_bus -source_file [file join $gbus uvw_general_bus.dcp] \
    -clock_enable_pairs {dut_axi_aclk dut_axi_aclk_en 1}
read_verilog [file join $gbus uvw_general_bus_Stub.v]
set periph_build [file join $profile build]
if {[info exists ::airan_peripherals_build_dir]} {
    set periph_build $::airan_peripherals_build_dir
}
foreach {name dir} [list \
    airan_host_adapter_bd [file join $soc build platform_dcps airan_host_adapter_bd] \
    airan_ddr_backend [file join $baseline build ip] \
    airan_peripherals_bd_wrapper $periph_build] {
    set dcp [file join $dir $name.dcp]
    if {![file isfile $dcp]} {error "Compiled IP required: $dcp"}
    set_blackbox -module $name -source_file $dcp
    read_verilog [file join $dir ${name}_Stub.v]
}
set ::airan_ddr_ip_constraints_imported 1
source [file join $soc platform ddr_phy_port_bindings.tcl]
