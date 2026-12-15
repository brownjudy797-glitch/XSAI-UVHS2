`default_nettype none
// One reset island for the coherent CPU cluster. HSM starts/stops harts in
// software; an individual hart must not be hard-reset while it owns cache data.
module airan_smp_rc_control (
 input wire [2:0] pcie_irq,
 input wire clk, input wire rstn,
 input wire cpu_hold, input wire ddr_calib_done, input wire data_ready,
 input wire [31:0] boot_address, input wire uart_irq,
 output wire ctrl_aresetn, output wire data_aresetn,
 output wire rearm_required, output wire cpu_reset,
 output wire [1:0] hart_reset,
 output wire [95:0] hart_reset_vector,
 output wire [63:0] ext_intrs
);
 wire data_arstn, cpu_block;
 reg [47:0] stable_vector = 48'h10000000;
 airan_reset_sync u_ctrl (.clk(clk),.arstn(rstn),.resetn(ctrl_aresetn));
 airan_reset_coordinator u_coordinator (
  .clk(clk),.ctrl_aresetn(ctrl_aresetn),.cpu_hold(cpu_hold),
  .ddr_calib_done(ddr_calib_done),.data_aresetn(data_aresetn),
  .data_ready(data_ready),.data_arstn(data_arstn),
  .cpu_block(cpu_block),.rearm_required(rearm_required));
 airan_reset_sync u_data (.clk(clk),.arstn(data_arstn),.resetn(data_aresetn));
 airan_reset_ctrl u_cpu (.clk(clk),.system_aresetn(data_aresetn),
  .cpu_hold(cpu_block),.memory_ready(data_ready),.cpu_reset(cpu_reset));
 always @(posedge clk or negedge ctrl_aresetn)
  if (!ctrl_aresetn) stable_vector <= 48'h10000000;
  else if (cpu_reset) stable_vector <= {16'b0,boot_address};
 assign hart_reset = {2{cpu_reset}};
 assign hart_reset_vector = {stable_vector,stable_vector};
 // The shared PLIC distributes source4 to its per-hart contexts internally.
 // Do not duplicate UART into multiple external source bits.
 airan_irq_map u_irq (.uart_irq(uart_irq),.eth_business_irq(1'b0),
  .eth_usrp_irq(1'b0),.usb_host_irq(1'b0),.platform_irq({29'b0, pcie_irq}),.ext_intrs(ext_intrs));
endmodule
`default_nettype wire
