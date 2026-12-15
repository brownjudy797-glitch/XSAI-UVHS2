// Independent dual-hart candidate; not active or FPGA signoff-tested.
`timescale 1ns/1ps
// CANDIDATE ONLY. Not an active build top. Cold bring-up only; no hot reset recovery claim.
// CPU must remain in reset for initial host-only scratch DMA testing.
`default_nettype none
module airan_pcie_ddr_smp_top (
    input wire  i_clk,
    input wire  i_rstn,
    input wire  i_rtc_clk,
    input wire  i_uart_rx,
    output wire  o_uart_tx,
    output wire  DDR4_DIMM_ACT_N,
    output wire [16:0] DDR4_DIMM_A,
    output wire [1:0] DDR4_DIMM_BA,
    output wire [1:0] DDR4_DIMM_BG,
    output wire [1:0] DDR4_DIMM_CK_N,
    output wire [1:0] DDR4_DIMM_CK_P,
    output wire [1:0] DDR4_DIMM_CKE,
    output wire [3:0] DDR4_DIMM_CS_N,
    inout wire [8:0] DDR4_DIMM_DM,
    inout wire [71:0] DDR4_DIMM_DQ,
    inout wire [8:0] DDR4_DIMM_DQS_N,
    inout wire [8:0] DDR4_DIMM_DQS_P,
    output wire [1:0] DDR4_DIMM_ODT,
    output wire  DDR4_DIMM_RST_B,
    input wire  FP_CLK_200M_N,
    input wire  FP_CLK_200M_P,
    input wire  DDR4_DIMM_ALERT_N,
    input wire  DDR4_DIMM_EVENT_N,
    output wire  DDR4_DIMM_PARITY,
    input wire [3:0] pci_exp_rxp,
    input wire [3:0] pci_exp_rxn,
    output wire [3:0] pci_exp_txp,
    output wire [3:0] pci_exp_txn,
    input wire  sys_clk_p,
    input wire  sys_clk_n,
    input wire  sys_rst_n
);
wire pcie_clk, pcie_resetn;
wire global_resetn = i_rstn & pcie_resetn;
(* ASYNC_REG = "TRUE" *) reg [3:0] reset_release;
always @(posedge i_clk or negedge global_resetn)
 if (!global_resetn) reset_release <= 4'b0; else reset_release <= {reset_release[2:0],1'b1};
wire system_resetn = reset_release[3];
wire [63:0] s_axi_pcie_araddr;
wire [1:0] s_axi_pcie_arburst;
wire [3:0] s_axi_pcie_arcache;
wire [3:0] s_axi_pcie_arid;
wire [7:0] s_axi_pcie_arlen;
wire [0:0] s_axi_pcie_arlock;
wire [2:0] s_axi_pcie_arprot;
wire [3:0] s_axi_pcie_arqos;
wire  s_axi_pcie_arready;
wire [2:0] s_axi_pcie_arsize;
wire  s_axi_pcie_arvalid;
wire [63:0] s_axi_pcie_awaddr;
wire [1:0] s_axi_pcie_awburst;
wire [3:0] s_axi_pcie_awcache;
wire [3:0] s_axi_pcie_awid;
wire [7:0] s_axi_pcie_awlen;
wire [0:0] s_axi_pcie_awlock;
wire [2:0] s_axi_pcie_awprot;
wire [3:0] s_axi_pcie_awqos;
wire  s_axi_pcie_awready;
wire [2:0] s_axi_pcie_awsize;
wire  s_axi_pcie_awvalid;
wire [3:0] s_axi_pcie_bid;
wire  s_axi_pcie_bready;
wire [1:0] s_axi_pcie_bresp;
wire  s_axi_pcie_bvalid;
wire [255:0] s_axi_pcie_rdata;
wire [3:0] s_axi_pcie_rid;
wire  s_axi_pcie_rlast;
wire  s_axi_pcie_rready;
wire [1:0] s_axi_pcie_rresp;
wire  s_axi_pcie_rvalid;
wire [255:0] s_axi_pcie_wdata;
wire  s_axi_pcie_wlast;
wire  s_axi_pcie_wready;
wire [31:0] s_axi_pcie_wstrb;
wire  s_axi_pcie_wvalid;
assign s_axi_pcie_awqos = 4'b0;
assign s_axi_pcie_arqos = 4'b0;
(* MARK_DEBUG = "true" *) wire  status_o_ctrl_aresetn;
(* MARK_DEBUG = "true" *) wire  status_o_data_aresetn;
(* MARK_DEBUG = "true" *) wire  status_o_cpu_rearm_required;
(* MARK_DEBUG = "true" *) wire  status_o_cpu_reset;
(* MARK_DEBUG = "true" *) wire  status_o_cpu_halted;
(* MARK_DEBUG = "true" *) wire  status_o_cpu_critical_error;
airan_linux_pcie_dma_smp_top u_platform (
.i_pcie_axi_clk(pcie_clk),
.i_dma_fabric_aresetn(system_resetn),
.s_axi_pcie_araddr(s_axi_pcie_araddr),
.s_axi_pcie_arburst(s_axi_pcie_arburst),
.s_axi_pcie_arcache(s_axi_pcie_arcache),
.s_axi_pcie_arid(s_axi_pcie_arid),
.s_axi_pcie_arlen(s_axi_pcie_arlen),
.s_axi_pcie_arlock(s_axi_pcie_arlock),
.s_axi_pcie_arprot(s_axi_pcie_arprot),
.s_axi_pcie_arqos(s_axi_pcie_arqos),
.s_axi_pcie_arready(s_axi_pcie_arready),
.s_axi_pcie_arsize(s_axi_pcie_arsize),
.s_axi_pcie_arvalid(s_axi_pcie_arvalid),
.s_axi_pcie_awaddr(s_axi_pcie_awaddr),
.s_axi_pcie_awburst(s_axi_pcie_awburst),
.s_axi_pcie_awcache(s_axi_pcie_awcache),
.s_axi_pcie_awid(s_axi_pcie_awid),
.s_axi_pcie_awlen(s_axi_pcie_awlen),
.s_axi_pcie_awlock(s_axi_pcie_awlock),
.s_axi_pcie_awprot(s_axi_pcie_awprot),
.s_axi_pcie_awqos(s_axi_pcie_awqos),
.s_axi_pcie_awready(s_axi_pcie_awready),
.s_axi_pcie_awsize(s_axi_pcie_awsize),
.s_axi_pcie_awvalid(s_axi_pcie_awvalid),
.s_axi_pcie_bid(s_axi_pcie_bid),
.s_axi_pcie_bready(s_axi_pcie_bready),
.s_axi_pcie_bresp(s_axi_pcie_bresp),
.s_axi_pcie_bvalid(s_axi_pcie_bvalid),
.s_axi_pcie_rdata(s_axi_pcie_rdata),
.s_axi_pcie_rid(s_axi_pcie_rid),
.s_axi_pcie_rlast(s_axi_pcie_rlast),
.s_axi_pcie_rready(s_axi_pcie_rready),
.s_axi_pcie_rresp(s_axi_pcie_rresp),
.s_axi_pcie_rvalid(s_axi_pcie_rvalid),
.s_axi_pcie_wdata(s_axi_pcie_wdata),
.s_axi_pcie_wlast(s_axi_pcie_wlast),
.s_axi_pcie_wready(s_axi_pcie_wready),
.s_axi_pcie_wstrb(s_axi_pcie_wstrb),
.s_axi_pcie_wvalid(s_axi_pcie_wvalid),
.i_clk(i_clk),
.i_rstn(system_resetn),
.i_rtc_clk(i_rtc_clk),
.i_uart_rx(i_uart_rx),
.o_uart_tx(o_uart_tx),
.o_ctrl_aresetn(status_o_ctrl_aresetn),
.o_data_aresetn(status_o_data_aresetn),
.o_cpu_rearm_required(status_o_cpu_rearm_required),
.o_cpu_reset(status_o_cpu_reset),
.o_cpu_halted(status_o_cpu_halted),
.o_cpu_critical_error(status_o_cpu_critical_error),
.DDR4_DIMM_ACT_N(DDR4_DIMM_ACT_N),
.DDR4_DIMM_A(DDR4_DIMM_A),
.DDR4_DIMM_BA(DDR4_DIMM_BA),
.DDR4_DIMM_BG(DDR4_DIMM_BG),
.DDR4_DIMM_CK_N(DDR4_DIMM_CK_N),
.DDR4_DIMM_CK_P(DDR4_DIMM_CK_P),
.DDR4_DIMM_CKE(DDR4_DIMM_CKE),
.DDR4_DIMM_CS_N(DDR4_DIMM_CS_N),
.DDR4_DIMM_DM(DDR4_DIMM_DM),
.DDR4_DIMM_DQ(DDR4_DIMM_DQ),
.DDR4_DIMM_DQS_N(DDR4_DIMM_DQS_N),
.DDR4_DIMM_DQS_P(DDR4_DIMM_DQS_P),
.DDR4_DIMM_ODT(DDR4_DIMM_ODT),
.DDR4_DIMM_RST_B(DDR4_DIMM_RST_B),
.ecc_interrupt(),
.s_axi_ecc_ctrl_araddr(32'b0),
.s_axi_ecc_ctrl_arprot(3'b0),
.s_axi_ecc_ctrl_arready(),
.s_axi_ecc_ctrl_arvalid('0),
.s_axi_ecc_ctrl_awaddr(32'b0),
.s_axi_ecc_ctrl_awprot(3'b0),
.s_axi_ecc_ctrl_awready(),
.s_axi_ecc_ctrl_awvalid('0),
.s_axi_ecc_ctrl_bready('0),
.s_axi_ecc_ctrl_bresp(),
.s_axi_ecc_ctrl_bvalid(),
.s_axi_ecc_ctrl_rdata(),
.s_axi_ecc_ctrl_rready('0),
.s_axi_ecc_ctrl_rresp(),
.s_axi_ecc_ctrl_rvalid(),
.s_axi_ecc_ctrl_wdata(32'b0),
.s_axi_ecc_ctrl_wready(),
.s_axi_ecc_ctrl_wstrb(4'b0),
.s_axi_ecc_ctrl_wvalid('0),
.FP_CLK_200M_N(FP_CLK_200M_N),
.FP_CLK_200M_P(FP_CLK_200M_P),
.DDR4_DIMM_ALERT_N(DDR4_DIMM_ALERT_N),
.DDR4_DIMM_EVENT_N(DDR4_DIMM_EVENT_N),
.DDR4_DIMM_PARITY(DDR4_DIMM_PARITY)
);
qdma_ep_wrapper u_qdma (
.BUFG_GT_CE(1'b1),
.M_AXI_araddr(s_axi_pcie_araddr),
.M_AXI_arburst(s_axi_pcie_arburst),
.M_AXI_arcache(s_axi_pcie_arcache),
.M_AXI_arid(s_axi_pcie_arid),
.M_AXI_arlen(s_axi_pcie_arlen),
.M_AXI_arlock(s_axi_pcie_arlock),
.M_AXI_arprot(s_axi_pcie_arprot),
.M_AXI_arready(s_axi_pcie_arready),
.M_AXI_arsize(s_axi_pcie_arsize),
.M_AXI_aruser(),
.M_AXI_arvalid(s_axi_pcie_arvalid),
.M_AXI_awaddr(s_axi_pcie_awaddr),
.M_AXI_awburst(s_axi_pcie_awburst),
.M_AXI_awcache(s_axi_pcie_awcache),
.M_AXI_awid(s_axi_pcie_awid),
.M_AXI_awlen(s_axi_pcie_awlen),
.M_AXI_awlock(s_axi_pcie_awlock),
.M_AXI_awprot(s_axi_pcie_awprot),
.M_AXI_awready(s_axi_pcie_awready),
.M_AXI_awsize(s_axi_pcie_awsize),
.M_AXI_awuser(),
.M_AXI_awvalid(s_axi_pcie_awvalid),
.M_AXI_bid(s_axi_pcie_bid),
.M_AXI_bready(s_axi_pcie_bready),
.M_AXI_bresp(s_axi_pcie_bresp),
.M_AXI_bvalid(s_axi_pcie_bvalid),
.M_AXI_rdata(s_axi_pcie_rdata),
.M_AXI_rid(s_axi_pcie_rid),
.M_AXI_rlast(s_axi_pcie_rlast),
.M_AXI_rready(s_axi_pcie_rready),
.M_AXI_rresp(s_axi_pcie_rresp),
.M_AXI_rvalid(s_axi_pcie_rvalid),
.M_AXI_wdata(s_axi_pcie_wdata),
.M_AXI_wlast(s_axi_pcie_wlast),
.M_AXI_wready(s_axi_pcie_wready),
.M_AXI_wstrb(s_axi_pcie_wstrb),
.M_AXI_wuser(),
.M_AXI_wvalid(s_axi_pcie_wvalid),
.apb3clk(1'b0),
.axi_aclk(pcie_clk),
.axi_aresetn(pcie_resetn),
.dsc_crdt_in_crdt(16'b0),
.dsc_crdt_in_dir('0),
.dsc_crdt_in_fence('0),
.dsc_crdt_in_qid(11'b0),
.dsc_crdt_in_rdy(),
.dsc_crdt_in_valid('0),
.pcie_mgt_grx_n(pci_exp_rxn),
.pcie_mgt_grx_p(pci_exp_rxp),
.pcie_mgt_gtx_n(pci_exp_txn),
.pcie_mgt_gtx_p(pci_exp_txp),
.pcie_refclk_clk_n(sys_clk_n),
.pcie_refclk_clk_p(sys_clk_p),
.phy_rdy_out(),
.qsts_out_data(),
.qsts_out_op(),
.qsts_out_port_id(),
.qsts_out_qid(),
.qsts_out_rdy(1'b1),
.qsts_out_vld(),
.soft_reset_n(1'b1),
.sys_reset(sys_rst_n),
.tm_dsc_sts_avl(),
.tm_dsc_sts_byp(),
.tm_dsc_sts_dir(),
.tm_dsc_sts_error(),
.tm_dsc_sts_irq_arm(),
.tm_dsc_sts_mm(),
.tm_dsc_sts_pidx(),
.tm_dsc_sts_port_id(),
.tm_dsc_sts_qen(),
.tm_dsc_sts_qid(),
.tm_dsc_sts_qinv(),
.tm_dsc_sts_rdy(1'b1),
.tm_dsc_sts_valid(),
.user_lnk_up(),
.usr_irq_ack(),
.usr_irq_fail(),
.usr_irq_fnc(8'b0),
.usr_irq_valid('0),
.usr_irq_vec(11'b0)
);
endmodule
`default_nettype wire
