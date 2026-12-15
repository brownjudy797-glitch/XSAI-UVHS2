set ::airan_boardfile [file normalize [file join [file dirname [info script]] boardfile_gpio.tcl]]
set ::airan_platform_import [file normalize [file join [file dirname [info script]] import_generated_ips.tcl]]
set ::airan_platform_top_rtl [file normalize [file join [file dirname [info script]] .. rtl airan_linux_board_top.v]]
set ::airan_platform_top airan_linux_board_top
proc airan_require_platform {} {
    foreach name {airan_boardfile airan_platform_import airan_platform_top_rtl} {
        set path [set ::$name]
        if {$path eq "" || ![file isfile $path]} {error "Minimum Linux platform missing real binding: $name. No compilation started."}
    }
}
