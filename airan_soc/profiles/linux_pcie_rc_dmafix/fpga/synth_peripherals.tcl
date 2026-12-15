set profile [file normalize [file join [file dirname [info script]] ..]]
set work [file join $profile build peripherals]
cd $work
set_param general.maxThreads 4
open_project $work/project/rc_peripherals.xpr
set bd [get_files */airan_peripherals_bd.bd]
set runs [get_runs -filter {IS_SYNTHESIS == 1 && NAME != synth_1}]
foreach run $runs {
    wait_on_run $run
    if {[get_property PROGRESS $run] ne "100%" || ![llength [glob -nocomplain -directory [get_property DIRECTORY $run] *.dcp]]} {error "IP synthesis incomplete: $run [get_property PROGRESS $run] [get_property STATUS $run]"}
}
generate_target all $bd
update_compile_order -fileset sources_1
synth_design -top airan_peripherals_bd_wrapper -mode out_of_context -part xcvp1902-vsva6865-2MP-e-S
write_checkpoint -force $profile/build/airan_peripherals_bd_wrapper.dcp
write_verilog -force -mode synth_stub $profile/build/airan_peripherals_bd_wrapper_Stub.v
puts DIRECT_RC_PERIPHERALS_SYNTH_PASS
exit 0
