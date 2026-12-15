# Only optimize if native STA sees a real setup violation. Never change timing exceptions.
proc airan_fix_setup_if_needed {} {
    set worst [get_timing_paths -delay_type max -max_paths 1 -nworst 1]
    set slack [get_property SLACK $worst]
    puts "AIRAN_POSTROUTE_WNS $slack"
    if {$slack < 0.0} {
        report_timing -delay_type max -max_paths 10 -file $::bitstream_dir/airan_before_fix.rpt
        puts "AIRAN_POSTROUTE_PHYS_OPT_START"
        phys_opt_design
        set final [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
        puts "AIRAN_POSTROUTE_PHYS_OPT_FINISH $final"
        report_timing -delay_type max -max_paths 10 -file $::bitstream_dir/airan_after_fix.rpt
    }
}
airan_fix_setup_if_needed
source /home/suat/nexst-uvhs2/airan_soc/profiles/linux_pcie_dma/bringup_ddr/uvhs/calibration_init.tcl
report_bus_skew -warn_on_violation -file $::bitstream_dir/pnr_bus_skew.rpt
report_clocks -file $::bitstream_dir/pnr_clocks.rpt
check_timing -verbose -file $::bitstream_dir/pnr_check_timing.rpt
report_drc -file $::bitstream_dir/pnr_rc_drc.rpt
foreach {kind pattern site} {
    gt {PRIMITIVE_SUBGROUP == GT && NAME =~ */gt_quad_0/*} GTYP_QUAD_S3X0Y2
    block {REF_NAME =~ PCIE50*} PCIE50_S3X0Y2
    ref {REF_NAME == IBUFDS_GTE5} GTYP_REFCLK_S3X0Y5
} {
    set cells [get_cells -hier -filter "IS_PRIMITIVE == 1 && NAME =~ *u_peripherals* && ($pattern)"]
    if {[llength $cells] != 1 || [get_property LOC $cells] ne $site} {
        error "RC $kind is not placed at the tested site $site: $cells"
    }
    puts "DIRECT_RC_SITE $kind $site"
}
