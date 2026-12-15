# UART CN1 on installed GPIO; no USB PHY constraints in this profile.
create_fpga -name b0.f0 -cells [get_cell -rtl .]
assign_pin {o_uart_tx} -connector b0.F0_APCP4 -index 112
assign_pin {i_uart_rx} -connector b0.F0_APCP4 -index 131
source /home/suat/nexst-uvhs2/airan_soc/platform/ddr4_pins.tcl

# Dedicated AIRAN clocks: platform GCLK2/3, excluding F1 shared GCLK0/1.
# CPU50MHz: APCP6[133] -> CM24/ CN24 differential pair.
# RTC1MHz: APCP9[133] -> CM58/ CN57 differential pair.
# Global clock pins are allocated by the clock-resource pool, not assign_pin.
# boardfile_gpio.tcl masks GCLK0/1; binding must choose GCLK2/3.
# tools/check_routed_signoff.py checks final CPU/RTC physical pins.
