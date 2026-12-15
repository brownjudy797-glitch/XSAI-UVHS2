set profile [file normalize [file join [file dirname [info script]] ..]]
if {[catch {
    puts [exec python3 [file join $profile tools verify_release.py]]
    set report [file join $profile build fpgas-before-download.txt]
    redirect -file $report {query -fpgas -all}
    set fh [open $report r]
    set status [read $fh]
    close $fh
    puts $status
    if {![regexp -line {^\S+[ \t]+B0\.F0[ \t]+B0\.F0[ \t]+on[ \t]+link (up|down)[ \t]+false[ \t]*$} $status]} {
        error "B0.F0 is not present, powered and unowned"
    }
    load_db -db [file join $profile hw_smp_rc.dat] -check_bit_file
    config -connector
    reset -name i_rstn -value 0
    set pdi [file normalize [file join $profile hw_smp_rc.dat Compile PnR B0 F0 MOD_b0_f0.bin]]
    download -board 0 -fpga 0 -file $pdi
    initialize
    config -clock -name i_clk -frequency 50MHz
    config -clock -name i_rtc_clk -frequency 1MHz
    config -clock -commit
    reset -name i_rstn -value 1
    after 2000
    query -clock
    query -ipinfo
    set ::airan_download_verified 1
    set ::airan_f0_exclusive_verified 1
    source [file join $profile uvhs boot_stress.tcl]
} failure]} {
    puts stderr "DIRECT_RC_BRINGUP_FAILED $failure"
    exit 1
}

exit
