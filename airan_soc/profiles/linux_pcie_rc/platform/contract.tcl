set profile [file normalize [file join [file dirname [info script]] ..]]
source [file join $profile ../linux_vendor_ddr/platform/contract.tcl]
set ::airan_platform_top airan_pcie_rc_board_top
set ::airan_platform_top_rtl [file join $profile build rtl airan_pcie_rc_board_top.v]
set ::airan_platform_import [file join $profile platform import_generated_ips.tcl]
