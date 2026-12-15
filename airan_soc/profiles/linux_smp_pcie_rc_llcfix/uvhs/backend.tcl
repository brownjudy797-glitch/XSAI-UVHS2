if {[catch {
set root [file normalize [file join [file dirname [info script]] ..]]
source [file join $root platform contract.tcl]
airan_require_platform
source [file join $root platform backend_bindings.tcl]
cd $root
## set the working space created in frontend
set_working_space hw_smp_rc.dat
set_parallel_option -max_threads 4 -max_processes 1 -label fpga
## need to create the system again for board assembling
source $::airan_boardfile

## we prefer to create a name for a design; this is optional; no impact
create_design -name airan_smp_pcie_rc_hgcp11

## read netlist
read_netlist 
link_design
# CDC raw-level net objects exist only in the linked compiler netlist.
source [file join $root uvhs ddr_cdc.tcl]
# Concrete live bring-up status, retained in the RTL and checked here after link.
set bringup_status [list \
 ${::airan_platform_top}.status_o_ctrl_aresetn \
 ${::airan_platform_top}.status_o_data_aresetn \
 ${::airan_platform_top}.status_o_cpu_reset \
 ${::airan_platform_top}.status_o_cpu_rearm_required \
 ${::airan_platform_top}.status_o_cpu_critical_error \
 ${::airan_platform_top}.u_platform.u_system.ui_status_final\[2\] \
 ${::airan_platform_top}.u_platform.u_system.ui_status_final\[0\] \
 ${::airan_platform_top}.u_platform.u_system.ui_status_final\[1\] \
 ${::airan_platform_top}.u_platform.u_system.data_ready]
probe_net -clock ${::airan_platform_top}.i_clk -add $bringup_status -error
trigger_net -add -group bringup_status -clock ${::airan_platform_top}.i_clk -signal $bringup_status -probe

##it's strongly recommended to put user setting in user data area
############### user data start#####################
## report resource hierarchical 
report_resource -depth 3

#set_localize_cells -all -cells [get_cell clkgen]

#create_generated_clock -name clk_internal_1 [get_xxx ]
#assign_pin sd_cmd -connector b0.F0_FMC0 -index 137
#sync_signal -signal [get_nets -of [get_ports sys_rst_n]] -add_sync -add_pipe

## if there is failure of clock scheme for internal (non-global (GCLK), non-transformed) clock, you can apply config_clock
## config_clock -feedback | localize | assign_group [get_clocks xxx]
## config_clock -ignore [get_pins|get_ports|get_clocks]
## however we perfered to use following before transform clock to specify the strategy to apply for those internal clock
##   create_generated_clock -name clk_internal_1 [get_xxx ]
##   config_clock -feedback | localize | assign_group
## the logic is you can handle those clock you concerned or you know; and leave others for tool to handle automatically

############### user data end  #####################

############### backend flow start##################
#############
##phase 1##
#############
instrument_design
sanitize_design
##check no drive, multiple drive, clock/reset ports for netlist from FE
check_design
init_runtime_data
trigger_probe -check
sweep_design
report_loop -timer -async

#############
##phase 2##
#############
## clock inference and transform
infer_clock
# Daughter-card clock objects become configurable only after clock inference.
# Verified against the installed P5 tool; doing this in source constraints is
# too early for ddr_ref_clk and returns a Tcl error without a diagnostic.
foreach clock {clk rtc_clk ddr_ref_clk pcie_ref_clk} {
    config_clock -fixed_frequency [get_clocks $clock]
}
report_clock -inferred
transform_clock

## check timing for missing constraint such as un-constraned end point, etc.
#check_timing -verbose
report_clock

#############
##phase 3##
#############
## instrument design for probe/trigger
trigger_probe -group
sweep_design -remap 
build_compute_graph 
##check no drive, multiple drive for netlist modified by BE
check_design
save_design -as before_part.design

#############
##phase 4##
#############
list_partition_constraints
report_phys_design -all                                        
# Use the LUT fill target already exercised by the two-hart F0 project.
set_fill_rate -fpga b0.f0 -lut 80
report_system_resource
instrument_design -sync
partition_design -tdc -tdss true
collect_metrics -label post_partition
check_partition_constraints 
## there is incremental partition flow
#partition_design -incremental reuse -design_fpga_mapping ./user_script_hsp/par_cell_plan.csv

instrument_design
localize_design -replicate_cell -clock -self_check
localize_design -data                               
sweep_design -keep_feedthrough
collect_metrics -label post_localization

route_design
instrument_design -pipe
redirect -file check_timing.post_route.rpt {check_timing -verbose}
collect_metrics -label post_routing                                            
save_metrics -private -description routing -output report_metrics.json

## it will help to check addtional rules such as "clock to TDM", ....
check_timing -verbose
save_design -as after_route.design

#############
##phase 5##
#############
insert_tdm
## report timing data after routing
report_system_performance -show_clock_relation -verbose
redirect -file report_path.post_tdm.rpt {report_path -normalize -exception -rtl -net -tdr -max_path 10000 -sort_by fmax}

## start Binding
reopt_design

bind_system 
## save runtime database
save_runtime_data

#############
##phase 6##
#############

## Run P&R 
# Keep other projects alive. Existing CPU PnR reached~75GiB; reserve margin.
save_design -as ready_for_fpga_compile.design
puts AIRAN_BACKEND_PREPARED_WAITING_FOR_MEMORY
exec python3 [file normalize [file join $root .. .. tools wait_compile_memory.py]] 140 >@stdout 2>@stderr
# Install the audited calibration/timing hook before native FPGA jobs start.
exec python3 [file join $root tools install_hooks.py] hw_smp_rc.dat >@stdout 2>@stderr &
compile_fpga

## report system performance again based on P&R result
redirect -file rpt.signoff_path {report_path -max_path 10000 -sort_by fmax}
redirect -file rpt.signoff_fmax {report_system_performance}

exec python3 [file join $root tools check_signoff.py] $root hw_smp_rc.dat airan_smp_pcie_rc_hgcp11 >@stdout 2>@stderr

## final merge and commit runtime DB
commit_runtime_data
############### backend flow end##################
} message]} {puts stderr "AIRAN_BACKEND_FAILED: $message"; exit 1}
puts AIRAN_UVHS_BACKEND_PASS
exit 0
