# Library only: sourcing this file performs NO hardware actions.
# Caller must verify current DB/download and exclusive F0 ownership first.
set ::airan_bringup_dir [file normalize [file join [file dirname [info script]] .. build bringup]]
proc airan_bin_write {path bytes} {set f [open $path wb];puts -nonewline $f $bytes;close $f}
proc airan_bin_read {path expected} {
    if {![file isfile $path] || [file size $path]!=$expected} {error "Missing/short DMA output $path"}
    set f [open $path rb];set value [read $f];close $f;return $value
}
proc airan_u32le {data offset} {
    binary scan [string range $data $offset [expr {$offset+3}]] c4 bytes
    if {[llength $bytes]!=4} {error "short DWORD"}
    set value 0;set shift 0
    foreach byte $bytes {set value [expr {$value | (($byte & 255)<<$shift)}];incr shift 8}
    return $value
}
proc airan_pattern {salt size} {
    set value ""
    for {set i 0} {$i<$size} {incr i 4} {
        set word [expr {((0x9e3779b9*($i/4+1)) ^ 0xa5c3cafe ^ $salt)&0xffffffff}]
        foreach shift {0 8 16 24} {append value [binary format c [expr {($word>>$shift)&255}]]}
    }
    return $value
}
proc airan_dma_read_file {instance address size file timeout} {
    # Reject unbounded host DMA before entering the native SDK.
    if {$size>1048576} {error "Use verified chunks of at most1MiB for DMA reads"}
    # Clear prior output so a failed read cannot reuse a stale PASS file.
    airan_bin_write $file ""
    gbus_dma_read -board 0 -fpga f0 -instance $instance -port 0 -channel 0 -addr $address -size $size -file $file -timeout $timeout
    return [airan_bin_read $file $size]
}
proc airan_dma_write_file {instance address size file timeout} {
    if {$size>1048576} {error "Use verified chunks of at most1MiB for DMA writes"}
    if {[file size $file]!=$size} {error "Bad input size $file"}
    gbus_dma_write -board 0 -fpga f0 -instance $instance -port 0 -channel 0 -addr $address -size $size -file $file -timeout $timeout
}
proc airan_run_memory_bringup {control_instance loader_instance command_timeout} {
    if {![info exists ::airan_download_verified] || !$::airan_download_verified} {error "Current AIRAN DB/download must be verified first"}
    if {![info exists ::airan_f0_exclusive_verified] || !$::airan_f0_exclusive_verified} {error "Exclusive F0 ownership must be verified first"}
    if {![string is integer -strict $control_instance] || ![string is integer -strict $loader_instance] || $control_instance<0 || $loader_instance<0 || $control_instance==$loader_instance} {error "Use distinct actual General Bus instance IDs from query -ipinfo; both use port0"}
    if {![string is integer -strict $command_timeout] || $command_timeout<=0} {error "Explicit SDK command timeout required"}
    file mkdir $::airan_bringup_dir
    set dir $::airan_bringup_dir
    # 256-bit General Bus requires32-byte aligned address and8-byte size multiple.
    set gpio [airan_dma_read_file $control_instance 0x11000 32 [file join $dir gpio_initial.bin] $command_timeout]
    if {([airan_u32le $gpio 0]&1)!=1} {error "CPU is not held; no memory writes performed"}
    if {[airan_u32le $gpio 8]!=0x10000000} {error "Unexpected CPU boot vector; verify current DB/configuration"}
    set boot_pattern [airan_pattern 0x10000000 1024]
    set source [file join $dir bootram_pattern.bin];airan_bin_write $source $boot_pattern
    airan_dma_write_file $control_instance 0xfc00 1024 $source $command_timeout
    set actual [airan_dma_read_file $control_instance 0xfc00 1024 [file join $dir bootram_readback.bin] $command_timeout]
    if {$actual ne $boot_pattern} {error "Boot RAM readback mismatch"}
    # Different payload at every address; read ALL after all writes to catch aliasing.
    set cases {}
    foreach address {0x80000000 0x90000000 0xb0000000 0xf0000000} {
        set tag [format %08x $address]
        set bytes [airan_pattern $address 1024]
        set source [file join $dir ddr_${tag}_pattern.bin];airan_bin_write $source $bytes
        airan_dma_write_file $loader_instance $address 1024 $source $command_timeout
        lappend cases [list $address $bytes $tag]
    }
    foreach case $cases {
        lassign $case address expected tag
        set actual [airan_dma_read_file $loader_instance $address 1024 [file join $dir ddr_${tag}_readback.bin] $command_timeout]
        if {$actual ne $expected} {error "DDR mismatch/alias at $tag"}
    }
    set gpio [airan_dma_read_file $control_instance 0x11000 32 [file join $dir gpio_final.bin] $command_timeout]
    if {([airan_u32le $gpio 0]&1)!=1} {error "CPU hold changed during test"}
    set report [open [file join $dir memory_test_result.txt] w]
    puts $report "BOOTRAM_1K_AND_DDR_4_DISTINCT_ADDRESSES_PASS; CPU remains held; not full32GB test or Linux boot"
    close $report
    puts BOOTRAM_1K_AND_DDR_4_DISTINCT_ADDRESSES_PASS
}
