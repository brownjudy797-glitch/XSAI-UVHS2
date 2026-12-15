set profile [file normalize [file join [file dirname [info script]] ..]]
source [file join $profile ../linux_vendor_ddr/uvhs/ddr_cdc.tcl]
# These nets only feed the first stage of the three level IRQ synchronizers.
foreach irq {rc_misc_irq rc_msi0_irq rc_msi1_irq} {
    set selected {}
    foreach net [get_nets -hierarchical -name $irq] {
        if {$net eq "u_platform/u_system/u_soc/$irq" ||
            [string match "*/u_platform/u_system/u_soc/$irq" $net]} {
            lappend selected $net
        }
    }
    if {[llength $selected] != 1} {error "Expected one raw PCIe IRQ net $irq: $selected"}
    set_false_path -through $selected
}
