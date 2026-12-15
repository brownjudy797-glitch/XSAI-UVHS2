# Run only with a signed SMP RC image loaded onto B0.F0.
# The single RC loader validates DDR, writes and checks all four boot artifacts,
# releases the CPU cluster, and checks the aggregate PMA marker.
set profile [file normalize [file join [file dirname [info script]] ..]]
set single [file normalize [file join $profile ../linux_pcie_rc]]
set ::direct_rc_boot_profile $profile
set ::direct_rc_smp_defer_unavailable_critical_probe 1
set ::direct_rc_boot_verifier [file join $profile tools verify_offline.py]
try {
    source [file join $single uvhs boot_linux.tcl]
} finally {
    unset ::direct_rc_boot_profile ::direct_rc_boot_verifier \
          ::direct_rc_smp_defer_unavailable_critical_probe
}
foreach {hart address} {0 0x7e00 1 0x7e40} {
    set marker [airan_dma_read_file 1 $address 64 \
         [file join $::airan_bringup_dir hart$hart-marker.bin] 5000]
    if {[airan_u32le $marker 0] != 0x504d4131 ||
        [airan_u32le $marker 8] != $hart ||
        [airan_u32le $marker 16] != 0x287fffff} {
        error "SMP PCIe RC DMA aperture PMA verification failed on hart $hart"
    }
}
puts DIRECT_RC_TWO_HART_BOOT_RELEASED
flush stdout
