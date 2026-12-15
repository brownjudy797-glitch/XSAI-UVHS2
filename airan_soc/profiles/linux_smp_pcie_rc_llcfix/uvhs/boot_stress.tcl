# Run only with a signed SMP RC image loaded onto B0.F0.
# The single RC loader validates DDR, writes and checks all four boot artifacts,
# releases the CPU cluster, and checks the aggregate PMA marker.
set profile [file normalize [file join [file dirname [info script]] ..]]
set single [file normalize [file join $profile ../linux_pcie_rc]]
set ::direct_rc_boot_profile $profile
set ::direct_rc_smp_defer_unavailable_critical_probe 1
set ::direct_rc_boot_verifier [file join $profile tools verify_offline.py]
# Source after verified single-F0 download, initialization and stable clocks.
set profile [file normalize [file join [file dirname [info script]] ..]]
if {[info exists ::direct_rc_boot_profile]} {set profile $::direct_rc_boot_profile}
set baseline [file normalize [file join $profile ../linux_vendor_ddr]]
source [file join $baseline uvhs linux_loader.tcl]
set ::airan_bringup_dir [file join $profile build live-boot]
file mkdir $::airan_bringup_dir
foreach name {zero_1m.bin hold_cpu.bin release_cpu.bin} {
    file copy -force [file join $baseline build bringup $name] $::airan_bringup_dir
}
set verifier [file join $profile tools verify_boot.py]
if {[info exists ::direct_rc_boot_verifier]} {set verifier $::direct_rc_boot_verifier}
puts [exec python3 $verifier]
set status [file join $::airan_bringup_dir readiness.txt]
set top airan_pcie_rc_board_top
set ::rc_status [list $top.status_o_ctrl_aresetn $top.status_o_data_aresetn \
     $top.status_o_cpu_reset $top.status_o_cpu_critical_error $top.u_platform.u_system.data_ready]
readreg -list $::rc_status -output $status -hex
set fh [open $status r]
set report [read $fh]
close $fh
puts $report
foreach name $::rc_status expected {1 1 1 0 1} {
    set found 0
    foreach line [split $report "\n"] {
        if {[lindex $line 0] ne $name} {continue}
        set value [lindex $line 1]
        # A held CPU can have no readable debug sample for this aggregate.
        # SMP still requires DMA control readback and one boot marker per hart.
        if {$name eq "$top.status_o_cpu_critical_error" &&
            [info exists ::direct_rc_smp_defer_unavailable_critical_probe] &&
            $::direct_rc_smp_defer_unavailable_critical_probe &&
            [string equal -nocase $value X]} {
            puts DIRECT_RC_SMP_CRITICAL_PROBE_UNAVAILABLE_WHILE_HELD
            set found 1
            break
        }
        if {$value eq $expected ||
            ($name eq "$top.status_o_cpu_reset" && [string equal -nocase $value X])} {
            set found 1
        }
    }
    if {!$found} {error "F0 not ready: $name expected=$expected"}
}
set ::airan_vendor_linux_loaded 1
set ::airan_ddr_rw_verified 0
set ::airan_cpu_image_verified 0
set control 1
set loader 0
set timeout 5000
# Probe readback may be X for the optimized reset net. Check the actual
# reset request and boot vector through the initialized control interface.
airan_require_cpu_held $control $timeout
puts DIRECT_RC_CPU_HOLD_AND_VECTOR_VERIFIED
airan_run_memory_bringup $control $loader $timeout
set ::airan_ddr_rw_verified 1
airan_scrub_linux_ram $control $loader $timeout

set binary [file join $profile tests evict bootram.bin.dma.bin]
if {[lindex [exec sha256sum $binary] 0] ne "ee978c3fadfb67364aa26b1e767df53ae24b683c16a212524dc601b71ff63e3c"} {error "Test image changed"}
airan_write_verify_image_chunked $control 0 $binary bootram_bulk $timeout
set ::airan_cpu_image_verified 1
source [file join $profile uvhs check_bulk.tcl]
airan_set_cpu_hold $control 0 $timeout
after 2500
verify_hart_bulk $control $timeout
airan_set_cpu_hold $control 1 $timeout
