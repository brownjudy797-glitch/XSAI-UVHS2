set here [file normalize [file dirname [info script]]]
# Use the QDMA interface verified to preserve the DMA address above 2 GiB.
set ::airan_peripherals_build_dir [file normalize [file join $here ../../linux_pcie_rc_dmafix/build]]
source [file join $here ../../linux_pcie_rc/platform/import_generated_ips.tcl]
unset ::airan_peripherals_build_dir
