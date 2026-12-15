# Called only after the real physical wrapper/import supplies these bindings.
# Values below are interface requirements; source-synchronous IO delays remain
# explicit reviewed inputs, not fabricated from clock frequency.
if {[info exists ::airan_ddr_phy_ports]} {
    set p [dict get $::airan_ddr_phy_ports FP_CLK_200M_P]
    create_clock -name ddr_ref_clk -per 5 [get_ports -rtl ${::airan_platform_top}.$p]
    if {![info exists ::airan_ddr_ip_constraints_imported] || !$::airan_ddr_ip_constraints_imported} {
        error "Native DDR IP timing/physical constraints must be imported; no handwritten DQ/DQS substitute."
    }
}
if {[info exists ::airan_usb_phy_ports]} {
    foreach {signal name period} {PIPE_PCLK usb_pipe_pclk 4 ULPI_CLK usb_ulpi_clk 16.666667} {
        set p [dict get $::airan_usb_phy_ports $signal]
        create_clock -name $name -per $period [get_ports -rtl ${::airan_platform_top}.$p]
    }
    if {![info exists ::airan_usb_io_delays] || [llength $::airan_usb_io_delays] == 0} {
        error "USB source-synchronous min/max IO delays are missing. No blanket false path is applied."
    }
    # Reviewed entries: {input|output signal PIPE_PCLK|ULPI_CLK min_ns max_ns}.
    foreach spec $::airan_usb_io_delays {
        lassign $spec direction signal clock_signal low high
        if {$direction ni {input output} || ![string is double -strict $low] || ![string is double -strict $high] || $low>$high} {
            error "Invalid reviewed USB delay entry: $spec"
        }
        switch -- $clock_signal {
            PIPE_PCLK {set clock_name usb_pipe_pclk}
            ULPI_CLK {set clock_name usb_ulpi_clk}
            default {error "Unknown USB IO timing clock: $clock_signal"}
        }
        set pin [get_ports -rtl ${::airan_platform_top}.[dict get $::airan_usb_phy_ports $signal]]
        set_${direction}_delay -clock [get_clocks $clock_name] -min $low $pin
        set_${direction}_delay -clock [get_clocks $clock_name] -max $high $pin
    }
}
