set profile [file normalize [file join [file dirname [info script]] ..]]
set candidate [file join $profile build airan_peripherals_bd_wrapper.dcp]
set reference [file join $profile ../pcie_rc_f0/generated/candidate-gen3-build/candidate_f0_routed.dcp]
set mode [lindex $argv 0]
if {$mode eq "reference"} {
    open_checkpoint $reference
} else {
    open_checkpoint $candidate
}
foreach {kind pattern site} {
    gt {PRIMITIVE_SUBGROUP == GT && NAME =~ */gt_quad_0/*} GTYP_QUAD_S3X0Y2
    block {REF_NAME =~ PCIE50*} PCIE50_S3X0Y2
    ref {REF_NAME == IBUFDS_GTE5} GTYP_REFCLK_S3X0Y5
} {
    set cells [get_cells -hier -filter "IS_PRIMITIVE == 1 && ($pattern)"]
    if {[llength $cells] != 1} {error "Expected one PCIe $kind primitive: $cells"}
    puts "RC_IP_CELL $kind $cells [get_property REF_NAME $cells] [get_property LOC $cells]"
    if {$mode eq "reference"} {
        if {[get_property LOC $cells] ne $site} {error "Reference $kind not on $site"}
    } else {
        set_property LOC $site $cells
    }
}
if {$mode ne "reference"} {
    set blackboxes [get_cells -hier -filter {IS_BLACKBOX == 1}]
    if {[llength $blackboxes]} {error "Unresolved RC DCP blackboxes: $blackboxes"}
    set pmcs [get_cells -hier -filter {IS_PRIMITIVE == 1 && (REF_NAME =~ PMC* || REF_NAME =~ PS9*)}]
    if {[llength $pmcs]} {error "Duplicate platform processing system: $pmcs"}
    set refclk [get_ports pcie_refclk_clk_p]
    if {![llength [get_clocks -quiet -of_objects $refclk]]} {
        create_clock -name pcie_rc_reference -period 10 $refclk
    }
    report_clocks -file [file join $profile build rc_ip_clocks.rpt]
    set temp [file join $profile build airan_peripherals_bd_wrapper.placed.dcp]
    write_checkpoint -force $temp
    file rename -force $temp $candidate
}
puts DIRECT_RC_IP_VERIFIED
exit 0
