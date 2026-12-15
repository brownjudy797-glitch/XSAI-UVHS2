// Readiness for the DDR-only minimum system: actual native UI AXI reset release
// AND calibration, synchronized/held in CPU clock domain. No tied-high readiness.
// Host software must still test/scrub DDR and load images before releasing CPU.
module airan_ddr_ready (
    input wire clk,
    input wire ctrl_aresetn,
    input wire ddr_calib_done,
    input wire ddr_ui_aresetn,
    output wire ready
);
    wire ready_async = ctrl_aresetn & ddr_calib_done & ddr_ui_aresetn;
    airan_reset_sync u_ready_hold (.clk(clk), .arstn(ready_async), .resetn(ready));
endmodule
