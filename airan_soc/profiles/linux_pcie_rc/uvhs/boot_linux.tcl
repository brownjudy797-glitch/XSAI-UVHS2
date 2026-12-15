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
set image_dir [file join $profile build boot]
foreach {instance address file} [list $loader 0x80000000 fw_jump.bin \
        $loader 0x80200000 Image $loader 0x88000000 airan.dtb $control 0 bootram.bin] {
    set path [file join $image_dir $file.dma.bin]
    set name [string map {. _} $file]
    airan_write_verify_image_chunked $instance $address $path $name $timeout
}
set ::airan_cpu_image_verified 1
airan_set_cpu_hold $control 0 $timeout
after 2500
set marker [airan_dma_read_file $control 0x7f00 64 [file join $::airan_bringup_dir pma-marker.bin] $timeout]
if {[airan_u32le $marker 0] != 0x504d4131 || [airan_u32le $marker 8] != 0x287fffff} {
    error "CPU did not verify its noncacheable DMA aperture"
}
puts DIRECT_RC_XIANGSHAN_BOOT_RELEASED
flush stdout
