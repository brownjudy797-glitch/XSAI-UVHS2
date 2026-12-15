source uvhs/check_bulk.tcl
set ::airan_bringup_dir .
proc airan_dma_read_file {c a n f t} {
    set h [expr {$a==0x7e40}]
    set status 0x504d4131
    set stage 117
    if {$::test eq "bad" && $h} {set status 0x504d4146}
    if {$::test eq "wrong_id"} {set h 0}
    if {$::test eq "partial" && $h} {set stage 12}
    return [dict create 0 $status 8 $h 16 0x287fffff 52 $stage]
}
proc airan_u32le {m o} {dict get $m $o}
proc after {ms} {}
foreach test {good bad wrong_id partial} {
    set rc [catch {verify_hart_bulk 1 5000} result]
    if {$rc != ($test ne "good")} {error "incorrect outcome $test: $result"}
    puts "MOCK $test accepted=[expr {!$rc}]"
}
