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
    source [file join $profile uvhs boot_linux.tcl]
} failure]} {
    puts stderr "DIRECT_RC_BRINGUP_FAILED $failure"
    exit 1
}
# Reuse the verified F0 runtime. The server serves only the upper 32 KiB
# of Boot RAM, after the DDR and dual-hart PMA checks have passed.
if {[catch {
    source [file normalize [file join $profile .. .. software gbus_terminal server.tcl]]
    set ipc [file join $profile build gbus-ipc-[pid]]
    file mkdir $ipc
    file attributes $ipc -permissions 0700
    set pidfile [file join $profile build gbus-server.pid]
    set fh [open $pidfile.new w]
    puts $fh [pid]
    close $fh
    file rename -force $pidfile.new $pidfile
    while {1} {
        if {![catch {airan_gbus_terminal_serve $ipc} issue]} {break}
        puts stderr "GBUS_TERMINAL_RETRY $issue"
        after 2000
    }
    file delete $pidfile
} why]} {
    puts stderr "GBUS_TERMINAL_FAILED $why (UART remains available)"
    flush stderr
}
vwait ::direct_rc_session_done
exit
