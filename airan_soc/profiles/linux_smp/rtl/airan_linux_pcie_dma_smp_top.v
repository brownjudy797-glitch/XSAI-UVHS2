// Independent dual-hart candidate; not active or FPGA signoff-tested.
// EXPERIMENTAL logical integration, not the active board top.
// i_dma_fabric_aresetn must come from a coordinated/quiescent reset controller.
// PCIe AXI ports are internal QDMA connections, not package pins.
// Physical QDMA/GT/refclock/PERST and V1 board mapping are still required.
// General Bus platform source integration. NOT yet an active compilation top.
// Requires newly regenerated AXI4 General Bus Stub/DCP and generated host adapter BD.
// Do not import old AXI3/128-bit DCP. Main platform timing/electrical signoff pending.
// System derives DDR readiness from native UI reset/calibration, never tied high.
// ECC control port/interrupt and DDR ALERT/EVENT policy remain platform boundaries.
// SYSBUS pins intentionally open at each General Bus IP, matching vendor demo.
// UVHS GENERALBUS/HBD metadata must bind these during platform compilation.
`default_nettype none
module airan_linux_pcie_dma_smp_top (
    input wire i_pcie_axi_clk,
    input wire i_dma_fabric_aresetn,
    input wire [63:0] s_axi_pcie_araddr,
    input wire [1:0] s_axi_pcie_arburst,
    input wire [3:0] s_axi_pcie_arcache,
    input wire [3:0] s_axi_pcie_arid,
    input wire [7:0] s_axi_pcie_arlen,
    input wire [0:0] s_axi_pcie_arlock,
    input wire [2:0] s_axi_pcie_arprot,
    input wire [3:0] s_axi_pcie_arqos,
    output wire  s_axi_pcie_arready,
    input wire [2:0] s_axi_pcie_arsize,
    input wire  s_axi_pcie_arvalid,
    input wire [63:0] s_axi_pcie_awaddr,
    input wire [1:0] s_axi_pcie_awburst,
    input wire [3:0] s_axi_pcie_awcache,
    input wire [3:0] s_axi_pcie_awid,
    input wire [7:0] s_axi_pcie_awlen,
    input wire [0:0] s_axi_pcie_awlock,
    input wire [2:0] s_axi_pcie_awprot,
    input wire [3:0] s_axi_pcie_awqos,
    output wire  s_axi_pcie_awready,
    input wire [2:0] s_axi_pcie_awsize,
    input wire  s_axi_pcie_awvalid,
    output wire [3:0] s_axi_pcie_bid,
    input wire  s_axi_pcie_bready,
    output wire [1:0] s_axi_pcie_bresp,
    output wire  s_axi_pcie_bvalid,
    output wire [255:0] s_axi_pcie_rdata,
    output wire [3:0] s_axi_pcie_rid,
    output wire  s_axi_pcie_rlast,
    input wire  s_axi_pcie_rready,
    output wire [1:0] s_axi_pcie_rresp,
    output wire  s_axi_pcie_rvalid,
    input wire [255:0] s_axi_pcie_wdata,
    input wire  s_axi_pcie_wlast,
    output wire  s_axi_pcie_wready,
    input wire [31:0] s_axi_pcie_wstrb,
    input wire  s_axi_pcie_wvalid,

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
    wire [23:0] s_axi_ctrl_awaddr;
    wire [2:0] s_axi_ctrl_awprot;
    wire  s_axi_ctrl_awvalid;
    wire  s_axi_ctrl_awready;
    wire [23:0] s_axi_ctrl_araddr;
    wire [2:0] s_axi_ctrl_arprot;
    wire  s_axi_ctrl_arvalid;
    wire  s_axi_ctrl_arready;
    wire [31:0] s_axi_ctrl_wdata;
    wire [3:0] s_axi_ctrl_wstrb;
    wire  s_axi_ctrl_wvalid;
    wire  s_axi_ctrl_wready;
    wire [1:0] s_axi_ctrl_bresp;
    wire  s_axi_ctrl_bvalid;
    wire  s_axi_ctrl_bready;
    wire [31:0] s_axi_ctrl_rdata;
    wire [1:0] s_axi_ctrl_rresp;
    wire  s_axi_ctrl_rvalid;
    wire  s_axi_ctrl_rready;
    wire [7:0] s_axi_host_dma_awid;
    wire [47:0] s_axi_host_dma_awaddr;
    wire [7:0] s_axi_host_dma_awlen;
    wire [2:0] s_axi_host_dma_awsize;
    wire [1:0] s_axi_host_dma_awburst;
    wire  s_axi_host_dma_awlock;
    wire [3:0] s_axi_host_dma_awcache;
    wire [2:0] s_axi_host_dma_awprot;
    wire [3:0] s_axi_host_dma_awqos;
    wire  s_axi_host_dma_awvalid;
    wire  s_axi_host_dma_awready;
    wire [7:0] s_axi_host_dma_arid;
    wire [47:0] s_axi_host_dma_araddr;
    wire [7:0] s_axi_host_dma_arlen;
    wire [2:0] s_axi_host_dma_arsize;
    wire [1:0] s_axi_host_dma_arburst;
    wire  s_axi_host_dma_arlock;
    wire [3:0] s_axi_host_dma_arcache;
    wire [2:0] s_axi_host_dma_arprot;
    wire [3:0] s_axi_host_dma_arqos;
    wire  s_axi_host_dma_arvalid;
    wire  s_axi_host_dma_arready;
    wire [255:0] s_axi_host_dma_wdata;
    wire [31:0] s_axi_host_dma_wstrb;
    wire  s_axi_host_dma_wlast;
    wire  s_axi_host_dma_wvalid;
    wire  s_axi_host_dma_wready;
    wire [7:0] s_axi_host_dma_bid;
    wire [1:0] s_axi_host_dma_bresp;
    wire  s_axi_host_dma_bvalid;
    wire  s_axi_host_dma_bready;
    wire [7:0] s_axi_host_dma_rid;
    wire [255:0] s_axi_host_dma_rdata;
    wire [1:0] s_axi_host_dma_rresp;
    wire  s_axi_host_dma_rlast;
    wire  s_axi_host_dma_rvalid;
    wire  s_axi_host_dma_rready;
    wire [7:0] gbus_control_awid;
    wire [63:0] gbus_control_awaddr;
    wire [7:0] gbus_control_awlen;
    wire [2:0] gbus_control_awsize;
    wire [1:0] gbus_control_awburst;
    wire  gbus_control_awlock;
    wire [3:0] gbus_control_awcache;
    wire [2:0] gbus_control_awprot;
    wire [3:0] gbus_control_awqos;
    wire [3:0] gbus_control_awregion;
    wire  gbus_control_awvalid;
    wire  gbus_control_awready;
    wire [7:0] gbus_control_arid;
    wire [63:0] gbus_control_araddr;
    wire [7:0] gbus_control_arlen;
    wire [2:0] gbus_control_arsize;
    wire [1:0] gbus_control_arburst;
    wire  gbus_control_arlock;
    wire [3:0] gbus_control_arcache;
    wire [2:0] gbus_control_arprot;
    wire [3:0] gbus_control_arqos;
    wire [3:0] gbus_control_arregion;
    wire  gbus_control_arvalid;
    wire  gbus_control_arready;
    wire [255:0] gbus_control_wdata;
    wire [31:0] gbus_control_wstrb;
    wire  gbus_control_wlast;
    wire  gbus_control_wvalid;
    wire  gbus_control_wready;
    wire [7:0] gbus_control_bid;
    wire [1:0] gbus_control_bresp;
    wire  gbus_control_bvalid;
    wire  gbus_control_bready;
    wire [7:0] gbus_control_rid;
    wire [255:0] gbus_control_rdata;
    wire [1:0] gbus_control_rresp;
    wire  gbus_control_rlast;
    wire  gbus_control_rvalid;
    wire  gbus_control_rready;
    wire [7:0] gbus_loader_awid;
    wire [63:0] gbus_loader_awaddr;
    wire [7:0] gbus_loader_awlen;
    wire [2:0] gbus_loader_awsize;
    wire [1:0] gbus_loader_awburst;
    wire  gbus_loader_awlock;
    wire [3:0] gbus_loader_awcache;
    wire [2:0] gbus_loader_awprot;
    wire [3:0] gbus_loader_awqos;
    wire [3:0] gbus_loader_awregion;
    wire  gbus_loader_awvalid;
    wire  gbus_loader_awready;
    wire [7:0] gbus_loader_arid;
    wire [63:0] gbus_loader_araddr;
    wire [7:0] gbus_loader_arlen;
    wire [2:0] gbus_loader_arsize;
    wire [1:0] gbus_loader_arburst;
    wire  gbus_loader_arlock;
    wire [3:0] gbus_loader_arcache;
    wire [2:0] gbus_loader_arprot;
    wire [3:0] gbus_loader_arqos;
    wire [3:0] gbus_loader_arregion;
    wire  gbus_loader_arvalid;
    wire  gbus_loader_arready;
    wire [255:0] gbus_loader_wdata;
    wire [31:0] gbus_loader_wstrb;
    wire  gbus_loader_wlast;
    wire  gbus_loader_wvalid;
    wire  gbus_loader_wready;
    wire [7:0] gbus_loader_bid;
    wire [1:0] gbus_loader_bresp;
    wire  gbus_loader_bvalid;
    wire  gbus_loader_bready;
    wire [7:0] gbus_loader_rid;
    wire [255:0] gbus_loader_rdata;
    wire [1:0] gbus_loader_rresp;
    wire  gbus_loader_rlast;
    wire  gbus_loader_rvalid;
    wire  gbus_loader_rready;
    wire [7:0] gbus_dma_awid;
    wire [47:0] gbus_dma_awaddr;
    wire [7:0] gbus_dma_awlen;
    wire [2:0] gbus_dma_awsize;
    wire [1:0] gbus_dma_awburst;
    wire  gbus_dma_awlock;
    wire [3:0] gbus_dma_awcache;
    wire [2:0] gbus_dma_awprot;
    wire [3:0] gbus_dma_awqos;
    wire  gbus_dma_awvalid;
    wire  gbus_dma_awready;
    wire [7:0] gbus_dma_arid;
    wire [47:0] gbus_dma_araddr;
    wire [7:0] gbus_dma_arlen;
    wire [2:0] gbus_dma_arsize;
    wire [1:0] gbus_dma_arburst;
    wire  gbus_dma_arlock;
    wire [3:0] gbus_dma_arcache;
    wire [2:0] gbus_dma_arprot;
    wire [3:0] gbus_dma_arqos;
    wire  gbus_dma_arvalid;
    wire  gbus_dma_arready;
    wire [255:0] gbus_dma_wdata;
    wire [31:0] gbus_dma_wstrb;
    wire  gbus_dma_wlast;
    wire  gbus_dma_wvalid;
    wire  gbus_dma_wready;
    wire [7:0] gbus_dma_bid;
    wire [1:0] gbus_dma_bresp;
    wire  gbus_dma_bvalid;
    wire  gbus_dma_bready;
    wire [7:0] gbus_dma_rid;
    wire [255:0] gbus_dma_rdata;
    wire [1:0] gbus_dma_rresp;
    wire  gbus_dma_rlast;
    wire  gbus_dma_rvalid;
    wire  gbus_dma_rready;
    airan_linux_system_smp_top u_system (
        .i_clk(i_clk),
        .i_rstn(i_rstn),
        .i_rtc_clk(i_rtc_clk),
        .i_uart_rx(i_uart_rx),
        .o_uart_tx(o_uart_tx),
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
        .s_axi_host_dma_rready(s_axi_host_dma_rready),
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
        .FP_CLK_200M_N(FP_CLK_200M_N),
        .FP_CLK_200M_P(FP_CLK_200M_P),
        .DDR4_DIMM_ALERT_N(DDR4_DIMM_ALERT_N),
        .DDR4_DIMM_EVENT_N(DDR4_DIMM_EVENT_N),
        .DDR4_DIMM_PARITY(DDR4_DIMM_PARITY)
    );
    // SmartConnect's generated MI has ID width0: it restores upstream IDs itself.
    // Single downstream thread uses ID0; returning SoC BID/RID are unused here.
    assign gbus_dma_awid = 8'b0;
    assign gbus_dma_arid = 8'b0;
    // AXI REGION metadata is not exported by the generated adapter; not used for routing.
    airan_host_adapter_bd u_host_adapter (
        .aclk(i_clk),
        .ctrl_aresetn(o_ctrl_aresetn),
        .data_aresetn(o_data_aresetn),
        .m_axi_control_araddr(s_axi_ctrl_araddr),
        .m_axi_control_arprot(s_axi_ctrl_arprot),
        .m_axi_control_arready(s_axi_ctrl_arready),
        .m_axi_control_arvalid(s_axi_ctrl_arvalid),
        .m_axi_control_awaddr(s_axi_ctrl_awaddr),
        .m_axi_control_awprot(s_axi_ctrl_awprot),
        .m_axi_control_awready(s_axi_ctrl_awready),
        .m_axi_control_awvalid(s_axi_ctrl_awvalid),
        .m_axi_control_bready(s_axi_ctrl_bready),
        .m_axi_control_bresp(s_axi_ctrl_bresp),
        .m_axi_control_bvalid(s_axi_ctrl_bvalid),
        .m_axi_control_rdata(s_axi_ctrl_rdata),
        .m_axi_control_rready(s_axi_ctrl_rready),
        .m_axi_control_rresp(s_axi_ctrl_rresp),
        .m_axi_control_rvalid(s_axi_ctrl_rvalid),
        .m_axi_control_wdata(s_axi_ctrl_wdata),
        .m_axi_control_wready(s_axi_ctrl_wready),
        .m_axi_control_wstrb(s_axi_ctrl_wstrb),
        .m_axi_control_wvalid(s_axi_ctrl_wvalid),
        .m_axi_loader_araddr(gbus_dma_araddr),
        .m_axi_loader_arburst(gbus_dma_arburst),
        .m_axi_loader_arcache(gbus_dma_arcache),
        .m_axi_loader_arlen(gbus_dma_arlen),
        .m_axi_loader_arlock(gbus_dma_arlock),
        .m_axi_loader_arprot(gbus_dma_arprot),
        .m_axi_loader_arqos(gbus_dma_arqos),
        .m_axi_loader_arready(gbus_dma_arready),
        .m_axi_loader_arsize(gbus_dma_arsize),
        .m_axi_loader_arvalid(gbus_dma_arvalid),
        .m_axi_loader_awaddr(gbus_dma_awaddr),
        .m_axi_loader_awburst(gbus_dma_awburst),
        .m_axi_loader_awcache(gbus_dma_awcache),
        .m_axi_loader_awlen(gbus_dma_awlen),
        .m_axi_loader_awlock(gbus_dma_awlock),
        .m_axi_loader_awprot(gbus_dma_awprot),
        .m_axi_loader_awqos(gbus_dma_awqos),
        .m_axi_loader_awready(gbus_dma_awready),
        .m_axi_loader_awsize(gbus_dma_awsize),
        .m_axi_loader_awvalid(gbus_dma_awvalid),
        .m_axi_loader_bready(gbus_dma_bready),
        .m_axi_loader_bresp(gbus_dma_bresp),
        .m_axi_loader_bvalid(gbus_dma_bvalid),
        .m_axi_loader_rdata(gbus_dma_rdata),
        .m_axi_loader_rlast(gbus_dma_rlast),
        .m_axi_loader_rready(gbus_dma_rready),
        .m_axi_loader_rresp(gbus_dma_rresp),
        .m_axi_loader_rvalid(gbus_dma_rvalid),
        .m_axi_loader_wdata(gbus_dma_wdata),
        .m_axi_loader_wlast(gbus_dma_wlast),
        .m_axi_loader_wready(gbus_dma_wready),
        .m_axi_loader_wstrb(gbus_dma_wstrb),
        .m_axi_loader_wvalid(gbus_dma_wvalid),
        .s_axi_control_araddr(gbus_control_araddr),
        .s_axi_control_arburst(gbus_control_arburst),
        .s_axi_control_arcache(gbus_control_arcache),
        .s_axi_control_arid(gbus_control_arid),
        .s_axi_control_arlen(gbus_control_arlen),
        .s_axi_control_arlock(gbus_control_arlock),
        .s_axi_control_arprot(gbus_control_arprot),
        .s_axi_control_arqos(gbus_control_arqos),
        .s_axi_control_arready(gbus_control_arready),
        .s_axi_control_arsize(gbus_control_arsize),
        .s_axi_control_arvalid(gbus_control_arvalid),
        .s_axi_control_awaddr(gbus_control_awaddr),
        .s_axi_control_awburst(gbus_control_awburst),
        .s_axi_control_awcache(gbus_control_awcache),
        .s_axi_control_awid(gbus_control_awid),
        .s_axi_control_awlen(gbus_control_awlen),
        .s_axi_control_awlock(gbus_control_awlock),
        .s_axi_control_awprot(gbus_control_awprot),
        .s_axi_control_awqos(gbus_control_awqos),
        .s_axi_control_awready(gbus_control_awready),
        .s_axi_control_awsize(gbus_control_awsize),
        .s_axi_control_awvalid(gbus_control_awvalid),
        .s_axi_control_bid(gbus_control_bid),
        .s_axi_control_bready(gbus_control_bready),
        .s_axi_control_bresp(gbus_control_bresp),
        .s_axi_control_bvalid(gbus_control_bvalid),
        .s_axi_control_rdata(gbus_control_rdata),
        .s_axi_control_rid(gbus_control_rid),
        .s_axi_control_rlast(gbus_control_rlast),
        .s_axi_control_rready(gbus_control_rready),
        .s_axi_control_rresp(gbus_control_rresp),
        .s_axi_control_rvalid(gbus_control_rvalid),
        .s_axi_control_wdata(gbus_control_wdata),
        .s_axi_control_wlast(gbus_control_wlast),
        .s_axi_control_wready(gbus_control_wready),
        .s_axi_control_wstrb(gbus_control_wstrb),
        .s_axi_control_wvalid(gbus_control_wvalid),
        .s_axi_loader_araddr(gbus_loader_araddr),
        .s_axi_loader_arburst(gbus_loader_arburst),
        .s_axi_loader_arcache(gbus_loader_arcache),
        .s_axi_loader_arid(gbus_loader_arid),
        .s_axi_loader_arlen(gbus_loader_arlen),
        .s_axi_loader_arlock(gbus_loader_arlock),
        .s_axi_loader_arprot(gbus_loader_arprot),
        .s_axi_loader_arqos(gbus_loader_arqos),
        .s_axi_loader_arready(gbus_loader_arready),
        .s_axi_loader_arsize(gbus_loader_arsize),
        .s_axi_loader_arvalid(gbus_loader_arvalid),
        .s_axi_loader_awaddr(gbus_loader_awaddr),
        .s_axi_loader_awburst(gbus_loader_awburst),
        .s_axi_loader_awcache(gbus_loader_awcache),
        .s_axi_loader_awid(gbus_loader_awid),
        .s_axi_loader_awlen(gbus_loader_awlen),
        .s_axi_loader_awlock(gbus_loader_awlock),
        .s_axi_loader_awprot(gbus_loader_awprot),
        .s_axi_loader_awqos(gbus_loader_awqos),
        .s_axi_loader_awready(gbus_loader_awready),
        .s_axi_loader_awsize(gbus_loader_awsize),
        .s_axi_loader_awvalid(gbus_loader_awvalid),
        .s_axi_loader_bid(gbus_loader_bid),
        .s_axi_loader_bready(gbus_loader_bready),
        .s_axi_loader_bresp(gbus_loader_bresp),
        .s_axi_loader_bvalid(gbus_loader_bvalid),
        .s_axi_loader_rdata(gbus_loader_rdata),
        .s_axi_loader_rid(gbus_loader_rid),
        .s_axi_loader_rlast(gbus_loader_rlast),
        .s_axi_loader_rready(gbus_loader_rready),
        .s_axi_loader_rresp(gbus_loader_rresp),
        .s_axi_loader_rvalid(gbus_loader_rvalid),
        .s_axi_loader_wdata(gbus_loader_wdata),
        .s_axi_loader_wlast(gbus_loader_wlast),
        .s_axi_loader_wready(gbus_loader_wready),
        .s_axi_loader_wstrb(gbus_loader_wstrb),
        .s_axi_loader_wvalid(gbus_loader_wvalid)
    );
    uvw_general_bus u_host_control (
        .dut_axi_aclk(i_clk),
        .dut_axi_aclk_en(1'b1),
        .dut_axi_aresetn(o_ctrl_aresetn),
        .dut_axi_awid(gbus_control_awid),
        .dut_axi_awaddr(gbus_control_awaddr),
        .dut_axi_awlen(gbus_control_awlen),
        .dut_axi_awsize(gbus_control_awsize),
        .dut_axi_awburst(gbus_control_awburst),
        .dut_axi_awlock(gbus_control_awlock),
        .dut_axi_awcache(gbus_control_awcache),
        .dut_axi_awprot(gbus_control_awprot),
        .dut_axi_awqos(gbus_control_awqos),
        .dut_axi_awregion(gbus_control_awregion),
        .dut_axi_awvalid(gbus_control_awvalid),
        .dut_axi_awready(gbus_control_awready),
        .dut_axi_arid(gbus_control_arid),
        .dut_axi_araddr(gbus_control_araddr),
        .dut_axi_arlen(gbus_control_arlen),
        .dut_axi_arsize(gbus_control_arsize),
        .dut_axi_arburst(gbus_control_arburst),
        .dut_axi_arlock(gbus_control_arlock),
        .dut_axi_arcache(gbus_control_arcache),
        .dut_axi_arprot(gbus_control_arprot),
        .dut_axi_arqos(gbus_control_arqos),
        .dut_axi_arregion(gbus_control_arregion),
        .dut_axi_arvalid(gbus_control_arvalid),
        .dut_axi_arready(gbus_control_arready),
        .dut_axi_wdata(gbus_control_wdata),
        .dut_axi_wstrb(gbus_control_wstrb),
        .dut_axi_wlast(gbus_control_wlast),
        .dut_axi_wvalid(gbus_control_wvalid),
        .dut_axi_wready(gbus_control_wready),
        .dut_axi_bid(gbus_control_bid),
        .dut_axi_bresp(gbus_control_bresp),
        .dut_axi_bvalid(gbus_control_bvalid),
        .dut_axi_bready(gbus_control_bready),
        .dut_axi_rid(gbus_control_rid),
        .dut_axi_rdata(gbus_control_rdata),
        .dut_axi_rresp(gbus_control_rresp),
        .dut_axi_rlast(gbus_control_rlast),
        .dut_axi_rvalid(gbus_control_rvalid),
        .dut_axi_rready(gbus_control_rready),
        .sysbus_ghbd_i(),
        .sysbus_ghbd_o()
    );
    uvw_general_bus u_host_loader (
        .dut_axi_aclk(i_clk),
        .dut_axi_aclk_en(1'b1),
        .dut_axi_aresetn(o_data_aresetn),
        .dut_axi_awid(gbus_loader_awid),
        .dut_axi_awaddr(gbus_loader_awaddr),
        .dut_axi_awlen(gbus_loader_awlen),
        .dut_axi_awsize(gbus_loader_awsize),
        .dut_axi_awburst(gbus_loader_awburst),
        .dut_axi_awlock(gbus_loader_awlock),
        .dut_axi_awcache(gbus_loader_awcache),
        .dut_axi_awprot(gbus_loader_awprot),
        .dut_axi_awqos(gbus_loader_awqos),
        .dut_axi_awregion(gbus_loader_awregion),
        .dut_axi_awvalid(gbus_loader_awvalid),
        .dut_axi_awready(gbus_loader_awready),
        .dut_axi_arid(gbus_loader_arid),
        .dut_axi_araddr(gbus_loader_araddr),
        .dut_axi_arlen(gbus_loader_arlen),
        .dut_axi_arsize(gbus_loader_arsize),
        .dut_axi_arburst(gbus_loader_arburst),
        .dut_axi_arlock(gbus_loader_arlock),
        .dut_axi_arcache(gbus_loader_arcache),
        .dut_axi_arprot(gbus_loader_arprot),
        .dut_axi_arqos(gbus_loader_arqos),
        .dut_axi_arregion(gbus_loader_arregion),
        .dut_axi_arvalid(gbus_loader_arvalid),
        .dut_axi_arready(gbus_loader_arready),
        .dut_axi_wdata(gbus_loader_wdata),
        .dut_axi_wstrb(gbus_loader_wstrb),
        .dut_axi_wlast(gbus_loader_wlast),
        .dut_axi_wvalid(gbus_loader_wvalid),
        .dut_axi_wready(gbus_loader_wready),
        .dut_axi_bid(gbus_loader_bid),
        .dut_axi_bresp(gbus_loader_bresp),
        .dut_axi_bvalid(gbus_loader_bvalid),
        .dut_axi_bready(gbus_loader_bready),
        .dut_axi_rid(gbus_loader_rid),
        .dut_axi_rdata(gbus_loader_rdata),
        .dut_axi_rresp(gbus_loader_rresp),
        .dut_axi_rlast(gbus_loader_rlast),
        .dut_axi_rvalid(gbus_loader_rvalid),
        .dut_axi_rready(gbus_loader_rready),
        .sysbus_ghbd_i(),
        .sysbus_ghbd_o()
    );
    // SmartConnect MI uses one downstream ID; SI IDs are restored internally.
    assign s_axi_host_dma_awid = 8'b0;
    assign s_axi_host_dma_arid = 8'b0;
    airan_pcie_dma_fabric_wrapper u_dma_fabric (
        .dut_clk(i_clk),
        .fabric_aresetn(i_dma_fabric_aresetn),
        .m_axi_system_araddr(s_axi_host_dma_araddr),
        .m_axi_system_arburst(s_axi_host_dma_arburst),
        .m_axi_system_arcache(s_axi_host_dma_arcache),
        .m_axi_system_arlen(s_axi_host_dma_arlen),
        .m_axi_system_arlock(s_axi_host_dma_arlock),
        .m_axi_system_arprot(s_axi_host_dma_arprot),
        .m_axi_system_arqos(s_axi_host_dma_arqos),
        .m_axi_system_arready(s_axi_host_dma_arready),
        .m_axi_system_arsize(s_axi_host_dma_arsize),
        .m_axi_system_arvalid(s_axi_host_dma_arvalid),
        .m_axi_system_awaddr(s_axi_host_dma_awaddr),
        .m_axi_system_awburst(s_axi_host_dma_awburst),
        .m_axi_system_awcache(s_axi_host_dma_awcache),
        .m_axi_system_awlen(s_axi_host_dma_awlen),
        .m_axi_system_awlock(s_axi_host_dma_awlock),
        .m_axi_system_awprot(s_axi_host_dma_awprot),
        .m_axi_system_awqos(s_axi_host_dma_awqos),
        .m_axi_system_awready(s_axi_host_dma_awready),
        .m_axi_system_awsize(s_axi_host_dma_awsize),
        .m_axi_system_awvalid(s_axi_host_dma_awvalid),
        .m_axi_system_bready(s_axi_host_dma_bready),
        .m_axi_system_bresp(s_axi_host_dma_bresp),
        .m_axi_system_bvalid(s_axi_host_dma_bvalid),
        .m_axi_system_rdata(s_axi_host_dma_rdata),
        .m_axi_system_rlast(s_axi_host_dma_rlast),
        .m_axi_system_rready(s_axi_host_dma_rready),
        .m_axi_system_rresp(s_axi_host_dma_rresp),
        .m_axi_system_rvalid(s_axi_host_dma_rvalid),
        .m_axi_system_wdata(s_axi_host_dma_wdata),
        .m_axi_system_wlast(s_axi_host_dma_wlast),
        .m_axi_system_wready(s_axi_host_dma_wready),
        .m_axi_system_wstrb(s_axi_host_dma_wstrb),
        .m_axi_system_wvalid(s_axi_host_dma_wvalid),
        .pcie_axi_clk(i_pcie_axi_clk),
        .s_axi_gbus_araddr(gbus_dma_araddr),
        .s_axi_gbus_arburst(gbus_dma_arburst),
        .s_axi_gbus_arcache(gbus_dma_arcache),
        .s_axi_gbus_arid(gbus_dma_arid),
        .s_axi_gbus_arlen(gbus_dma_arlen),
        .s_axi_gbus_arlock(gbus_dma_arlock),
        .s_axi_gbus_arprot(gbus_dma_arprot),
        .s_axi_gbus_arqos(gbus_dma_arqos),
        .s_axi_gbus_arready(gbus_dma_arready),
        .s_axi_gbus_arsize(gbus_dma_arsize),
        .s_axi_gbus_arvalid(gbus_dma_arvalid),
        .s_axi_gbus_awaddr(gbus_dma_awaddr),
        .s_axi_gbus_awburst(gbus_dma_awburst),
        .s_axi_gbus_awcache(gbus_dma_awcache),
        .s_axi_gbus_awid(gbus_dma_awid),
        .s_axi_gbus_awlen(gbus_dma_awlen),
        .s_axi_gbus_awlock(gbus_dma_awlock),
        .s_axi_gbus_awprot(gbus_dma_awprot),
        .s_axi_gbus_awqos(gbus_dma_awqos),
        .s_axi_gbus_awready(gbus_dma_awready),
        .s_axi_gbus_awsize(gbus_dma_awsize),
        .s_axi_gbus_awvalid(gbus_dma_awvalid),
        .s_axi_gbus_bid(gbus_dma_bid),
        .s_axi_gbus_bready(gbus_dma_bready),
        .s_axi_gbus_bresp(gbus_dma_bresp),
        .s_axi_gbus_bvalid(gbus_dma_bvalid),
        .s_axi_gbus_rdata(gbus_dma_rdata),
        .s_axi_gbus_rid(gbus_dma_rid),
        .s_axi_gbus_rlast(gbus_dma_rlast),
        .s_axi_gbus_rready(gbus_dma_rready),
        .s_axi_gbus_rresp(gbus_dma_rresp),
        .s_axi_gbus_rvalid(gbus_dma_rvalid),
        .s_axi_gbus_wdata(gbus_dma_wdata),
        .s_axi_gbus_wlast(gbus_dma_wlast),
        .s_axi_gbus_wready(gbus_dma_wready),
        .s_axi_gbus_wstrb(gbus_dma_wstrb),
        .s_axi_gbus_wvalid(gbus_dma_wvalid),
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
        .s_axi_pcie_wvalid(s_axi_pcie_wvalid)
    );
endmodule
`default_nettype wire
