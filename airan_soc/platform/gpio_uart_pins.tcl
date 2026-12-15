# GPIO CN1 bridge: FPGA view, matching manual 30055 Rev0A section3.8.
# GPIO APCP1 -> F0 APCP4; GPIO VADJ must be1.5V (manual section4.3).
# UARTLite is115200/8N1; no RTS/CTS handshake is used.
assign_pin {o_uart_tx} -connector b0.F0_APCP4 -index 112
assign_pin {i_uart_rx} -connector b0.F0_APCP4 -index 131
