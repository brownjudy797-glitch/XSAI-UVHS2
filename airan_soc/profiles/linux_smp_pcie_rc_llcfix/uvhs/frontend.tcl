if {[catch {
set root [file normalize [file join [file dirname [info script]] ..]]
source [file join $root platform contract.tcl]
airan_require_platform
cd $root
create_working_space hw_smp_rc.dat
source $::airan_boardfile
source $::airan_platform_import
create_reset -port ${::airan_platform_top}.i_rstn -active 0
set_parallel_option -max_threads 2 -max_processes 2 -label frontend
set_parallel_option -max_threads 4 -max_processes 1 -label fpga
set_constraint_files ./uvhs/timing.tcl
set_partition_constraint_file ./uvhs/set_partition.tcl
# The reviewed import must load generated BD RTL and real IP DCP/stubs with
# UVHS clock-enable metadata, retaining XiangShan RTL for UVHS partitioning.
# Do not use a single blackbox DCP for the entire CPU/SoC.
read_verilog -sysv_2012 -file ./filelists/soc.f -mfcu
set fd [open ./filelists/platform_sources.f r]
foreach path [split [read $fd] \n] {
    set path [string trim $path]
    if {$path ne ""} {read_verilog -sysv_2012 $path}
}
close $fd
elaborate_design $::airan_platform_top
synthesize_design
save_working_space
} message]} {
    puts stderr "AIRAN_FRONTEND_FAILED: $message"
    exit 1
}
puts AIRAN_UVHS_FRONTEND_PASS
exit 0
