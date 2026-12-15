# Planned minimum layout: GPIO F0 APCP3..5; DDR F0 APCP21..23.
# USB planned24..26 remains unused; no pin or cable assignment there.
create_system_design -name VP1902_X4 -platform V1
config_hw -create_board_instance 1
config_hw -unplug_fpga b0.f1
config_hw -unplug_fpga b0.f2
config_hw -unplug_fpga b0.f3
config_hw -create_daughter_card UV_APCP_GPIO -instance gpio_inst0
config_hw -connect_daughter_card {b0.F0_APCP3 gpio_inst0.APCP0}
config_hw -connect_daughter_card {b0.F0_APCP4 gpio_inst0.APCP1}
config_hw -connect_daughter_card {b0.F0_APCP5 gpio_inst0.APCP2}
config_hw -create_daughter_card UV_APCP_DDR4 -instance ddr4_inst0
config_hw -connect_daughter_card {b0.F0_APCP21 ddr4_inst0.APCP0}
config_hw -connect_daughter_card {b0.F0_APCP22 ddr4_inst0.APCP1}
config_hw -connect_daughter_card {b0.F0_APCP23 ddr4_inst0.APCP2}
# AIRAN clock isolation: exclude GCLK0/1 on F0 only. The physical
# package pins below are derived from the installed V1 board/system files.
# Global clocks 0/1 are shared with another live project on F1.
# This is compiler resource masking, not a hardware runtime operation.
config_hw -mask -pin b0.f0.CN67
config_hw -mask -pin b0.f0.CN66
config_hw -mask -pin b0.f0.CM44
config_hw -mask -pin b0.f0.CN44
config_hw -assemble
config_hw -report
