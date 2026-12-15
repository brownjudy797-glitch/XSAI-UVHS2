// Independent dual-hart candidate; not active or FPGA signoff-tested.
// Minimal Linux system integration: CPU peripheral island + native DDR backend.
// Source integration only; not the active UVHS compilation top yet.
// DDR readiness comes from actual calibration/UI reset release with20 CPU-clock hold.
// Host control/DMA/ECC ports remain platform boundaries; no fake transport.
// ECC control AXI uses i_clk/o_data_aresetn. ecc_interrupt is exported, not yet routed to PLIC.
`default_nettype none
module airan_pcie_rc_system_top (
    input wire pcie_refclk_clk_p,
    input wire pcie_refclk_clk_n,
    input wire [3:0] pcie_mgt_grx_p,
    input wire [3:0] pcie_mgt_grx_n,
    output wire [3:0] pcie_mgt_gtx_p,
    output wire [3:0] pcie_mgt_gtx_n,
    input wire  i_clk,
    input wire  i_rstn,
    input wire  i_rtc_clk,
    input wire  i_uart_rx,
    output wire  o_uart_tx,
    output wire  o_ctrl_aresetn,
    output wire  o_data_aresetn,
    output wire  o_cpu_rearm_required,
    output wire  o_cpu_reset,
    output wire  o_cpu_halted,
    output wire  o_cpu_critical_error,
    input wire [23:0] s_axi_ctrl_awaddr,
    input wire [2:0] s_axi_ctrl_awprot,
    input wire  s_axi_ctrl_awvalid,
    output wire  s_axi_ctrl_awready,
    input wire [23:0] s_axi_ctrl_araddr,
    input wire [2:0] s_axi_ctrl_arprot,
    input wire  s_axi_ctrl_arvalid,
    output wire  s_axi_ctrl_arready,
    input wire [31:0] s_axi_ctrl_wdata,
    input wire [3:0] s_axi_ctrl_wstrb,
    input wire  s_axi_ctrl_wvalid,
    output wire  s_axi_ctrl_wready,
    output wire [1:0] s_axi_ctrl_bresp,
    output wire  s_axi_ctrl_bvalid,
    input wire  s_axi_ctrl_bready,
    output wire [31:0] s_axi_ctrl_rdata,
    output wire [1:0] s_axi_ctrl_rresp,
    output wire  s_axi_ctrl_rvalid,
    input wire  s_axi_ctrl_rready,
    input wire [7:0] s_axi_host_dma_awid,
    input wire [47:0] s_axi_host_dma_awaddr,
    input wire [7:0] s_axi_host_dma_awlen,
    input wire [2:0] s_axi_host_dma_awsize,
    input wire [1:0] s_axi_host_dma_awburst,
    input wire  s_axi_host_dma_awlock,
    input wire [3:0] s_axi_host_dma_awcache,
    input wire [2:0] s_axi_host_dma_awprot,
    input wire [3:0] s_axi_host_dma_awqos,
    input wire  s_axi_host_dma_awvalid,
    output wire  s_axi_host_dma_awready,
    input wire [7:0] s_axi_host_dma_arid,
    input wire [47:0] s_axi_host_dma_araddr,
    input wire [7:0] s_axi_host_dma_arlen,
    input wire [2:0] s_axi_host_dma_arsize,
    input wire [1:0] s_axi_host_dma_arburst,
    input wire  s_axi_host_dma_arlock,
    input wire [3:0] s_axi_host_dma_arcache,
    input wire [2:0] s_axi_host_dma_arprot,
    input wire [3:0] s_axi_host_dma_arqos,
    input wire  s_axi_host_dma_arvalid,
    output wire  s_axi_host_dma_arready,
    input wire [255:0] s_axi_host_dma_wdata,
    input wire [31:0] s_axi_host_dma_wstrb,
    input wire  s_axi_host_dma_wlast,
    input wire  s_axi_host_dma_wvalid,
    output wire  s_axi_host_dma_wready,
    output wire [7:0] s_axi_host_dma_bid,
    output wire [1:0] s_axi_host_dma_bresp,
    output wire  s_axi_host_dma_bvalid,
    input wire  s_axi_host_dma_bready,
    output wire [7:0] s_axi_host_dma_rid,
    output wire [255:0] s_axi_host_dma_rdata,
    output wire [1:0] s_axi_host_dma_rresp,
    output wire  s_axi_host_dma_rlast,
    output wire  s_axi_host_dma_rvalid,
    input wire  s_axi_host_dma_rready,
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
    output wire  ecc_interrupt,
    input wire [31:0] s_axi_ecc_ctrl_araddr,
    input wire [2:0] s_axi_ecc_ctrl_arprot,
    output wire  s_axi_ecc_ctrl_arready,
    input wire  s_axi_ecc_ctrl_arvalid,
    input wire [31:0] s_axi_ecc_ctrl_awaddr,
    input wire [2:0] s_axi_ecc_ctrl_awprot,
    output wire  s_axi_ecc_ctrl_awready,
    input wire  s_axi_ecc_ctrl_awvalid,
    input wire  s_axi_ecc_ctrl_bready,
    output wire [1:0] s_axi_ecc_ctrl_bresp,
    output wire  s_axi_ecc_ctrl_bvalid,
    output wire [31:0] s_axi_ecc_ctrl_rdata,
    input wire  s_axi_ecc_ctrl_rready,
    output wire [1:0] s_axi_ecc_ctrl_rresp,
    output wire  s_axi_ecc_ctrl_rvalid,
    input wire [31:0] s_axi_ecc_ctrl_wdata,
    output wire  s_axi_ecc_ctrl_wready,
    input wire [3:0] s_axi_ecc_ctrl_wstrb,
    input wire  s_axi_ecc_ctrl_wvalid,
    input wire  FP_CLK_200M_N,
    input wire  FP_CLK_200M_P,
    input wire  DDR4_DIMM_ALERT_N,
    input wire  DDR4_DIMM_EVENT_N,
    output wire  DDR4_DIMM_PARITY
);
    wire ddr_calib_done;
    wire ddr_ui_aresetn;
    wire data_ready;
    // Calibration is a DDR UI-domain level. The coordinator only consumes a
    // CPU-domain release; readiness still captures even a short raw fault.
    wire ddr_calib_cpu;
    airan_reset_sync u_calib_cpu (
        .clk(i_clk), .arstn(o_ctrl_aresetn & ddr_calib_done),
        .resetn(ddr_calib_cpu)
    );
    // Debug capture must sample synchronized status, never raw UI-domain nets.
    (* ASYNC_REG = "TRUE" *) reg [2:0] ui_status_meta = 3'b0;
    (* ASYNC_REG = "TRUE" *) reg [2:0] ui_status_sync = 3'b0;
    (* ASYNC_REG = "TRUE" *) reg [2:0] ui_status_final = 3'b0;
    always @(posedge i_clk) begin
        ui_status_meta <= {ecc_interrupt, ddr_ui_aresetn, ddr_calib_done};
        ui_status_sync <= ui_status_meta;
        ui_status_final <= ui_status_sync;
    end
    wire [5:0] m_axi_ddr_awid;
    wire [33:0] m_axi_ddr_awaddr;
    wire [7:0] m_axi_ddr_awlen;
    wire [2:0] m_axi_ddr_awsize;
    wire [1:0] m_axi_ddr_awburst;
    wire  m_axi_ddr_awlock;
    wire [3:0] m_axi_ddr_awcache;
    wire [2:0] m_axi_ddr_awprot;
    wire [3:0] m_axi_ddr_awqos;
    wire  m_axi_ddr_awvalid;
    wire  m_axi_ddr_awready;
    wire [5:0] m_axi_ddr_arid;
    wire [33:0] m_axi_ddr_araddr;
    wire [7:0] m_axi_ddr_arlen;
    wire [2:0] m_axi_ddr_arsize;
    wire [1:0] m_axi_ddr_arburst;
    wire  m_axi_ddr_arlock;
    wire [3:0] m_axi_ddr_arcache;
    wire [2:0] m_axi_ddr_arprot;
    wire [3:0] m_axi_ddr_arqos;
    wire  m_axi_ddr_arvalid;
    wire  m_axi_ddr_arready;
    wire [255:0] m_axi_ddr_wdata;
    wire [31:0] m_axi_ddr_wstrb;
    wire  m_axi_ddr_wlast;
    wire  m_axi_ddr_wvalid;
    wire  m_axi_ddr_wready;
    wire [5:0] m_axi_ddr_bid;
    wire [1:0] m_axi_ddr_bresp;
    wire  m_axi_ddr_bvalid;
    wire  m_axi_ddr_bready;
    wire [5:0] m_axi_ddr_rid;
    wire [255:0] m_axi_ddr_rdata;
    wire [1:0] m_axi_ddr_rresp;
    wire  m_axi_ddr_rlast;
    wire  m_axi_ddr_rvalid;
    wire  m_axi_ddr_rready;
    airan_smp_pcie_rc_cpu_top u_soc (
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
        .i_ddr_calib_done(ddr_calib_cpu),
        .i_data_ready(data_ready),
        .o_ctrl_aresetn(o_ctrl_aresetn),
        .o_data_aresetn(o_data_aresetn),
        .o_cpu_rearm_required(o_cpu_rearm_required),
        .o_cpu_reset(o_cpu_reset),
        .o_cpu_halted(o_cpu_halted),
        .o_cpu_critical_error(o_cpu_critical_error),
        .s_axi_ctrl_awaddr(s_axi_ctrl_awaddr),
        .s_axi_ctrl_awprot(s_axi_ctrl_awprot),
        .s_axi_ctrl_awvalid(s_axi_ctrl_awvalid),
        .s_axi_ctrl_awready(s_axi_ctrl_awready),
        .s_axi_ctrl_araddr(s_axi_ctrl_araddr),
        .s_axi_ctrl_arprot(s_axi_ctrl_arprot),
        .s_axi_ctrl_arvalid(s_axi_ctrl_arvalid),
        .s_axi_ctrl_arready(s_axi_ctrl_arready),
        .s_axi_ctrl_wdata(s_axi_ctrl_wdata),
        .s_axi_ctrl_wstrb(s_axi_ctrl_wstrb),
        .s_axi_ctrl_wvalid(s_axi_ctrl_wvalid),
        .s_axi_ctrl_wready(s_axi_ctrl_wready),
        .s_axi_ctrl_bresp(s_axi_ctrl_bresp),
        .s_axi_ctrl_bvalid(s_axi_ctrl_bvalid),
        .s_axi_ctrl_bready(s_axi_ctrl_bready),
        .s_axi_ctrl_rdata(s_axi_ctrl_rdata),
        .s_axi_ctrl_rresp(s_axi_ctrl_rresp),
        .s_axi_ctrl_rvalid(s_axi_ctrl_rvalid),
        .s_axi_ctrl_rready(s_axi_ctrl_rready),
        .m_axi_ddr_awid(m_axi_ddr_awid),
        .m_axi_ddr_awaddr(m_axi_ddr_awaddr),
        .m_axi_ddr_awlen(m_axi_ddr_awlen),
        .m_axi_ddr_awsize(m_axi_ddr_awsize),
        .m_axi_ddr_awburst(m_axi_ddr_awburst),
        .m_axi_ddr_awlock(m_axi_ddr_awlock),
        .m_axi_ddr_awcache(m_axi_ddr_awcache),
        .m_axi_ddr_awprot(m_axi_ddr_awprot),
        .m_axi_ddr_awqos(m_axi_ddr_awqos),
        .m_axi_ddr_awvalid(m_axi_ddr_awvalid),
        .m_axi_ddr_awready(m_axi_ddr_awready),
        .m_axi_ddr_arid(m_axi_ddr_arid),
        .m_axi_ddr_araddr(m_axi_ddr_araddr),
        .m_axi_ddr_arlen(m_axi_ddr_arlen),
        .m_axi_ddr_arsize(m_axi_ddr_arsize),
        .m_axi_ddr_arburst(m_axi_ddr_arburst),
        .m_axi_ddr_arlock(m_axi_ddr_arlock),
        .m_axi_ddr_arcache(m_axi_ddr_arcache),
        .m_axi_ddr_arprot(m_axi_ddr_arprot),
        .m_axi_ddr_arqos(m_axi_ddr_arqos),
        .m_axi_ddr_arvalid(m_axi_ddr_arvalid),
        .m_axi_ddr_arready(m_axi_ddr_arready),
        .m_axi_ddr_wdata(m_axi_ddr_wdata),
        .m_axi_ddr_wstrb(m_axi_ddr_wstrb),
        .m_axi_ddr_wlast(m_axi_ddr_wlast),
        .m_axi_ddr_wvalid(m_axi_ddr_wvalid),
        .m_axi_ddr_wready(m_axi_ddr_wready),
        .m_axi_ddr_bid(m_axi_ddr_bid),
        .m_axi_ddr_bresp(m_axi_ddr_bresp),
        .m_axi_ddr_bvalid(m_axi_ddr_bvalid),
        .m_axi_ddr_bready(m_axi_ddr_bready),
        .m_axi_ddr_rid(m_axi_ddr_rid),
        .m_axi_ddr_rdata(m_axi_ddr_rdata),
        .m_axi_ddr_rresp(m_axi_ddr_rresp),
        .m_axi_ddr_rlast(m_axi_ddr_rlast),
        .m_axi_ddr_rvalid(m_axi_ddr_rvalid),
        .m_axi_ddr_rready(m_axi_ddr_rready),
        .s_axi_host_dma_awid(s_axi_host_dma_awid),
        .s_axi_host_dma_awaddr(s_axi_host_dma_awaddr),
        .s_axi_host_dma_awlen(s_axi_host_dma_awlen),
        .s_axi_host_dma_awsize(s_axi_host_dma_awsize),
        .s_axi_host_dma_awburst(s_axi_host_dma_awburst),
        .s_axi_host_dma_awlock(s_axi_host_dma_awlock),
        .s_axi_host_dma_awcache(s_axi_host_dma_awcache),
        .s_axi_host_dma_awprot(s_axi_host_dma_awprot),
        .s_axi_host_dma_awqos(s_axi_host_dma_awqos),
        .s_axi_host_dma_awvalid(s_axi_host_dma_awvalid),
        .s_axi_host_dma_awready(s_axi_host_dma_awready),
        .s_axi_host_dma_arid(s_axi_host_dma_arid),
        .s_axi_host_dma_araddr(s_axi_host_dma_araddr),
        .s_axi_host_dma_arlen(s_axi_host_dma_arlen),
        .s_axi_host_dma_arsize(s_axi_host_dma_arsize),
        .s_axi_host_dma_arburst(s_axi_host_dma_arburst),
        .s_axi_host_dma_arlock(s_axi_host_dma_arlock),
        .s_axi_host_dma_arcache(s_axi_host_dma_arcache),
        .s_axi_host_dma_arprot(s_axi_host_dma_arprot),
        .s_axi_host_dma_arqos(s_axi_host_dma_arqos),
        .s_axi_host_dma_arvalid(s_axi_host_dma_arvalid),
        .s_axi_host_dma_arready(s_axi_host_dma_arready),
        .s_axi_host_dma_wdata(s_axi_host_dma_wdata),
        .s_axi_host_dma_wstrb(s_axi_host_dma_wstrb),
        .s_axi_host_dma_wlast(s_axi_host_dma_wlast),
        .s_axi_host_dma_wvalid(s_axi_host_dma_wvalid),
        .s_axi_host_dma_wready(s_axi_host_dma_wready),
        .s_axi_host_dma_bid(s_axi_host_dma_bid),
        .s_axi_host_dma_bresp(s_axi_host_dma_bresp),
        .s_axi_host_dma_bvalid(s_axi_host_dma_bvalid),
        .s_axi_host_dma_bready(s_axi_host_dma_bready),
        .s_axi_host_dma_rid(s_axi_host_dma_rid),
        .s_axi_host_dma_rdata(s_axi_host_dma_rdata),
        .s_axi_host_dma_rresp(s_axi_host_dma_rresp),
        .s_axi_host_dma_rlast(s_axi_host_dma_rlast),
        .s_axi_host_dma_rvalid(s_axi_host_dma_rvalid),
        .s_axi_host_dma_rready(s_axi_host_dma_rready)
    );
    airan_ddr_phy u_ddr (
        .aclk(i_clk),
        .data_aresetn(o_data_aresetn),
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
        .ecc_interrupt(ecc_interrupt),
        .global_aresetn(i_rstn),
        .init_calib_complete(ddr_calib_done),
        .s_axi_araddr(m_axi_ddr_araddr),
        .s_axi_arburst(m_axi_ddr_arburst),
        .s_axi_arcache(m_axi_ddr_arcache),
        .s_axi_arid(m_axi_ddr_arid),
        .s_axi_arlen(m_axi_ddr_arlen),
        .s_axi_arlock(m_axi_ddr_arlock),
        .s_axi_arprot(m_axi_ddr_arprot),
        .s_axi_arqos(m_axi_ddr_arqos),
        .s_axi_arready(m_axi_ddr_arready),
        .s_axi_arsize(m_axi_ddr_arsize),
        .s_axi_arvalid(m_axi_ddr_arvalid),
        .s_axi_awaddr(m_axi_ddr_awaddr),
        .s_axi_awburst(m_axi_ddr_awburst),
        .s_axi_awcache(m_axi_ddr_awcache),
        .s_axi_awid(m_axi_ddr_awid),
        .s_axi_awlen(m_axi_ddr_awlen),
        .s_axi_awlock(m_axi_ddr_awlock),
        .s_axi_awprot(m_axi_ddr_awprot),
        .s_axi_awqos(m_axi_ddr_awqos),
        .s_axi_awready(m_axi_ddr_awready),
        .s_axi_awsize(m_axi_ddr_awsize),
        .s_axi_awvalid(m_axi_ddr_awvalid),
        .s_axi_bid(m_axi_ddr_bid),
        .s_axi_bready(m_axi_ddr_bready),
        .s_axi_bresp(m_axi_ddr_bresp),
        .s_axi_bvalid(m_axi_ddr_bvalid),
        .s_axi_ecc_ctrl_araddr(s_axi_ecc_ctrl_araddr),
        .s_axi_ecc_ctrl_arprot(s_axi_ecc_ctrl_arprot),
        .s_axi_ecc_ctrl_arready(s_axi_ecc_ctrl_arready),
        .s_axi_ecc_ctrl_arvalid(s_axi_ecc_ctrl_arvalid),
        .s_axi_ecc_ctrl_awaddr(s_axi_ecc_ctrl_awaddr),
        .s_axi_ecc_ctrl_awprot(s_axi_ecc_ctrl_awprot),
        .s_axi_ecc_ctrl_awready(s_axi_ecc_ctrl_awready),
        .s_axi_ecc_ctrl_awvalid(s_axi_ecc_ctrl_awvalid),
        .s_axi_ecc_ctrl_bready(s_axi_ecc_ctrl_bready),
        .s_axi_ecc_ctrl_bresp(s_axi_ecc_ctrl_bresp),
        .s_axi_ecc_ctrl_bvalid(s_axi_ecc_ctrl_bvalid),
        .s_axi_ecc_ctrl_rdata(s_axi_ecc_ctrl_rdata),
        .s_axi_ecc_ctrl_rready(s_axi_ecc_ctrl_rready),
        .s_axi_ecc_ctrl_rresp(s_axi_ecc_ctrl_rresp),
        .s_axi_ecc_ctrl_rvalid(s_axi_ecc_ctrl_rvalid),
        .s_axi_ecc_ctrl_wdata(s_axi_ecc_ctrl_wdata),
        .s_axi_ecc_ctrl_wready(s_axi_ecc_ctrl_wready),
        .s_axi_ecc_ctrl_wstrb(s_axi_ecc_ctrl_wstrb),
        .s_axi_ecc_ctrl_wvalid(s_axi_ecc_ctrl_wvalid),
        .s_axi_rdata(m_axi_ddr_rdata),
        .s_axi_rid(m_axi_ddr_rid),
        .s_axi_rlast(m_axi_ddr_rlast),
        .s_axi_rready(m_axi_ddr_rready),
        .s_axi_rresp(m_axi_ddr_rresp),
        .s_axi_rvalid(m_axi_ddr_rvalid),
        .s_axi_wdata(m_axi_ddr_wdata),
        .s_axi_wlast(m_axi_ddr_wlast),
        .s_axi_wready(m_axi_ddr_wready),
        .s_axi_wstrb(m_axi_ddr_wstrb),
        .s_axi_wvalid(m_axi_ddr_wvalid),
        .FP_CLK_200M_N(FP_CLK_200M_N),
        .FP_CLK_200M_P(FP_CLK_200M_P),
        .DDR4_DIMM_ALERT_N(DDR4_DIMM_ALERT_N),
        .DDR4_DIMM_EVENT_N(DDR4_DIMM_EVENT_N),
        .DDR4_DIMM_PARITY(DDR4_DIMM_PARITY),
        .ddr_ui_aresetn(ddr_ui_aresetn)
    );
    airan_ddr_ready u_ddr_ready (
        .clk(i_clk), .ctrl_aresetn(o_ctrl_aresetn),
        .ddr_calib_done(ddr_calib_done), .ddr_ui_aresetn(ddr_ui_aresetn),
        .ready(data_ready)
    );
endmodule
`default_nettype wire
