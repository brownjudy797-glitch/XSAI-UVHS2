# Both harts execute exactly the previous 3 x 8 MiB tests. No live writes from host while running.
proc verify_hart_bulk {control timeout} {
    set previous {}
    set dir $::airan_bringup_dir
    for {set i 0} {$i < 180} {incr i} {
        set stages {}
        foreach {hart addr} {0 0x7e00 1 0x7e40} {
            set m [airan_dma_read_file $control $addr 64 [file join $dir bulk-hart$hart.bin] $timeout]
            set status [airan_u32le $m 0]
            set stage [airan_u32le $m 52]
            if {$status == 0x504d4146} {
                set cmp [airan_dma_read_file $control [expr {0x7d00+64*$hart}] 64 [file join $dir bulk-fail$hart.bin] $timeout]
                error "CPU DDR mismatch/trap hart=$hart compare=[binary encode hex $cmp] state=[binary encode hex $m]"
            }
            if {$status != 0x504d4131 || [airan_u32le $m 8] != $hart || [airan_u32le $m 16] != 0x287fffff} {
                error "PMA marker invalid hart=$hart raw=[binary encode hex $m]"
            }
            lappend stages $stage
        }
        if {$previous ne $stages} {puts "BULK_PROGRESS $stages";flush stdout; set previous $stages}
        if {$stages eq {117 117}} {
            puts "SMP_CPU_DDR_BULK_PASS harts=2 spans_per_hart=3 MiB_per_span=8"
            return
        }
        after 1000
    }
    error "Bare DDR test incomplete stages=$previous"
}
