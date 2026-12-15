// First-board minimum platform boundary: physical DDR/UART + managed clocks/reset.
// ECC control AXI is explicitly idle; ECC interrupt is retained for UHD probing.
// No Linux EDAC/ECC-control driver integration yet. Test/scrub DDR before CPU release.
// General Bus SYSBUS ports are bound by UVHS IP metadata, as in vendor gbus_demo.
`default_nettype none
module airan_pcie_rc_board_top (
    input wire pcie_refclk_clk_p,
    input wire pcie_refclk_clk_n,
    input wire [3:0] pcie_mgt_grx_p,
    input wire [3:0] pcie_mgt_grx_n,
    output wire [3:0] pcie_mgt_gtx_p,
    output wire [3:0] pcie_mgt_gtx_n,
    output wire pcie_perst_b,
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
    output wire  DDR4_DIMM_PARITY
);
    (* MARK_DEBUG="true" *) wire  status_o_ctrl_aresetn;
    (* MARK_DEBUG="true" *) wire  status_o_data_aresetn;
    (* MARK_DEBUG="true" *) wire  status_o_cpu_rearm_required;
    (* MARK_DEBUG="true" *) wire  status_o_cpu_reset;
    (* MARK_DEBUG="true" *) wire  status_o_cpu_halted;
    (* MARK_DEBUG="true" *) wire  status_o_cpu_critical_error;
    wire status_ecc_interrupt; // Raw UI level; probe ui_status_final[2] instead.
    airan_rc_perst u_perst (
        .clk(i_clk), .resetn(status_o_ctrl_aresetn), .perst_n(pcie_perst_b)
    );
    airan_pcie_rc_gbus_top u_platform (
        .pcie_refclk_clk_p(pcie_refclk_clk_p),
        .pcie_refclk_clk_n(pcie_refclk_clk_n),
        .pcie_mgt_grx_p(pcie_mgt_grx_p),
        .pcie_mgt_grx_n(pcie_mgt_grx_n),
        .pcie_mgt_gtx_p(pcie_mgt_gtx_p),
        .pcie_mgt_gtx_n(pcie_mgt_gtx_n),
        .i_clk(i_clk),
        .i_rstn(i_rstn),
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
        .ecc_interrupt(status_ecc_interrupt),
        .s_axi_ecc_ctrl_araddr(32'b0),
        .s_axi_ecc_ctrl_arprot(3'b0),
        .s_axi_ecc_ctrl_arready(),
        .s_axi_ecc_ctrl_arvalid(1'b0),
        .s_axi_ecc_ctrl_awaddr(32'b0),
        .s_axi_ecc_ctrl_awprot(3'b0),
        .s_axi_ecc_ctrl_awready(),
        .s_axi_ecc_ctrl_awvalid(1'b0),
        .s_axi_ecc_ctrl_bready(1'b1),
        .s_axi_ecc_ctrl_bresp(),
        .s_axi_ecc_ctrl_bvalid(),
        .s_axi_ecc_ctrl_rdata(),
        .s_axi_ecc_ctrl_rready(1'b1),
        .s_axi_ecc_ctrl_rresp(),
        .s_axi_ecc_ctrl_rvalid(),
        .s_axi_ecc_ctrl_wdata(32'b0),
        .s_axi_ecc_ctrl_wready(),
        .s_axi_ecc_ctrl_wstrb(4'b0),
        .s_axi_ecc_ctrl_wvalid(1'b0),
        .FP_CLK_200M_N(FP_CLK_200M_N),
        .FP_CLK_200M_P(FP_CLK_200M_P),
        .DDR4_DIMM_ALERT_N(DDR4_DIMM_ALERT_N),
        .DDR4_DIMM_EVENT_N(DDR4_DIMM_EVENT_N),
        .DDR4_DIMM_PARITY(DDR4_DIMM_PARITY)
    );
endmodule
`default_nettype wire
