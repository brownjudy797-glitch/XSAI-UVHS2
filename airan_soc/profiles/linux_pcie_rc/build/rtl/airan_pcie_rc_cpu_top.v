// Linux minimum profile: CPU, Boot RAM, physical UART, host control/DMA and DDR.
// Ethernet and USB controllers are absent, not fake or zero-response peripherals.
// 阅读顺序：u_ctrl_reset / u_data_reset / u_reset_coordinator / u_cpu_reset -> u_irq_map -> u_cpu -> u_peripherals。
// AE_CONFIRM 表示待合见确认的逻辑接口；尚未填写 DDR/网卡/USB 的物理管脚。
// CPU、复位和中断在本文件显式例化；UART、Boot RAM、AXI 互联在外围 BD 中。
// 外围 BD 还未生成，本次只补源码与连接，不编译、不下载。
// XiangShan AIRAN logical integration top -- Verilog-2001.
// CPU, reset, boot vector and interrupt wiring are explicit in this file.
// UART/boot RAM/JTAG/GPIO/SmartConnect instances are in airan_peripherals_bd,
// defined by fpga/create_soc_bd.tcl. That generated module does NOT exist yet;
// generate/validate the real BD before synthesis. No dummy module is supplied.
//
// AE_CONFIRM interfaces below are LOGICAL AXI boundaries, not DDR DQ, GTY,
// USB PHY, or package pins. Real controllers/PHY/boardfile remain to be bound.
// CPU UART is routed to the GPIO card CN1 (USB-to-UART bridge).
// o_uart_tx -> F0_APCP4[112]; i_uart_rx <- F0_APCP4[131].
// Host-side UART remains addressable but no longer bridges the CPU console.
// All external AXI ports share i_clk. Host control uses o_ctrl_aresetn;
// DDR PHY calibration must NOT be reset by o_data_aresetn.
// No clock-domain conversion
// or cache coherency is invented here. DMA bypasses the CPU caches.
// DDR output is 34-bit per the vendor IP limit. CPU/DMA remain 48-bit.
// SmartConnect must decode the 16-GiB aperture BEFORE address-width reduction;
// out-of-window requests must return DECERR, never alias low addresses.
// Keep the full 17-bit transaction ID; no manual address/ID slicing.
`default_nettype none
module airan_pcie_rc_cpu_top (
    input wire pcie_refclk_clk_p,
    input wire pcie_refclk_clk_n,
    input wire [3:0] pcie_mgt_grx_p,
    input wire [3:0] pcie_mgt_grx_n,
    output wire [3:0] pcie_mgt_gtx_p,
    output wire [3:0] pcie_mgt_gtx_n,
    // [KNOWN] i_clk=50 MHz, i_rtc_clk=1 MHz; i_rstn is active low.
    // [AE_CONFIRM] Clock delivery and physical pin bindings.
    // i_data_ready = aggregate data-endpoint initialization status, not AXI READY.
    // Both must be supplied by reviewed platform logic, not tied high.
    // Every external data-plane AXI master/slave must observe o_data_aresetn.
    // External IRQs must be active-high and already in the i_clk domain.
    // Control and data AXI reset outputs are active low; o_cpu_reset is active high.
    // o_cpu_rearm_required stays high until host hold=1 -> hold=0 after startup/fault.
    input  wire          i_clk,
    input  wire          i_rstn,
    input  wire          i_rtc_clk,
    input  wire          i_uart_rx,
    output wire          o_uart_tx,
    input  wire          i_ddr_calib_done,
    input  wire          i_data_ready,
    output wire          o_ctrl_aresetn,
    output wire          o_data_aresetn,
    output wire          o_cpu_rearm_required,
    output wire          o_cpu_reset,
    output wire          o_cpu_halted,
    output wire          o_cpu_critical_error,

    // HOST CONTROL / AE_CONFIRM: General Bus transport -> AXI4-Lite control port
    input  wire [23:0]   s_axi_ctrl_awaddr,
    input  wire [2:0]    s_axi_ctrl_awprot,
    input  wire          s_axi_ctrl_awvalid,
    output wire          s_axi_ctrl_awready,
    input  wire [23:0]   s_axi_ctrl_araddr,
    input  wire [2:0]    s_axi_ctrl_arprot,
    input  wire          s_axi_ctrl_arvalid,
    output wire          s_axi_ctrl_arready,
    input  wire [31:0]   s_axi_ctrl_wdata,
    input  wire [3:0]    s_axi_ctrl_wstrb,
    input  wire          s_axi_ctrl_wvalid,
    output wire          s_axi_ctrl_wready,
    output wire [1:0]    s_axi_ctrl_bresp,
    output wire          s_axi_ctrl_bvalid,
    input  wire          s_axi_ctrl_bready,
    output wire [31:0]   s_axi_ctrl_rdata,
    output wire [1:0]    s_axi_ctrl_rresp,
    output wire          s_axi_ctrl_rvalid,
    input  wire          s_axi_ctrl_rready,

    // DDR / AE_CONFIRM: real DDR controller, capacity, calibration, address/ID adaptation
    output wire [5:0]   m_axi_ddr_awid,
    output wire [33:0]   m_axi_ddr_awaddr,
    output wire [7:0]    m_axi_ddr_awlen,
    output wire [2:0]    m_axi_ddr_awsize,
    output wire [1:0]    m_axi_ddr_awburst,
    output wire          m_axi_ddr_awlock,
    output wire [3:0]    m_axi_ddr_awcache,
    output wire [2:0]    m_axi_ddr_awprot,
    output wire [3:0]    m_axi_ddr_awqos,
    output wire          m_axi_ddr_awvalid,
    input  wire          m_axi_ddr_awready,
    output wire [5:0]   m_axi_ddr_arid,
    output wire [33:0]   m_axi_ddr_araddr,
    output wire [7:0]    m_axi_ddr_arlen,
    output wire [2:0]    m_axi_ddr_arsize,
    output wire [1:0]    m_axi_ddr_arburst,
    output wire          m_axi_ddr_arlock,
    output wire [3:0]    m_axi_ddr_arcache,
    output wire [2:0]    m_axi_ddr_arprot,
    output wire [3:0]    m_axi_ddr_arqos,
    output wire          m_axi_ddr_arvalid,
    input  wire          m_axi_ddr_arready,
    output wire [255:0]  m_axi_ddr_wdata,
    output wire [31:0]   m_axi_ddr_wstrb,
    output wire          m_axi_ddr_wlast,
    output wire          m_axi_ddr_wvalid,
    input  wire          m_axi_ddr_wready,
    input  wire [5:0]   m_axi_ddr_bid,
    input  wire [1:0]    m_axi_ddr_bresp,
    input  wire          m_axi_ddr_bvalid,
    output wire          m_axi_ddr_bready,
    input  wire [5:0]   m_axi_ddr_rid,
    input  wire [255:0]  m_axi_ddr_rdata,
    input  wire [1:0]    m_axi_ddr_rresp,
    input  wire          m_axi_ddr_rlast,
    input  wire          m_axi_ddr_rvalid,
    output wire          m_axi_ddr_rready,

    // HOST IMAGE DMA / AE_CONFIRM: General Bus full AXI adapter
    input  wire [7:0]    s_axi_host_dma_awid,
    input  wire [47:0]   s_axi_host_dma_awaddr,
    input  wire [7:0]    s_axi_host_dma_awlen,
    input  wire [2:0]    s_axi_host_dma_awsize,
    input  wire [1:0]    s_axi_host_dma_awburst,
    input  wire          s_axi_host_dma_awlock,
    input  wire [3:0]    s_axi_host_dma_awcache,
    input  wire [2:0]    s_axi_host_dma_awprot,
    input  wire [3:0]    s_axi_host_dma_awqos,
    input  wire          s_axi_host_dma_awvalid,
    output wire          s_axi_host_dma_awready,
    input  wire [7:0]    s_axi_host_dma_arid,
    input  wire [47:0]   s_axi_host_dma_araddr,
    input  wire [7:0]    s_axi_host_dma_arlen,
    input  wire [2:0]    s_axi_host_dma_arsize,
    input  wire [1:0]    s_axi_host_dma_arburst,
    input  wire          s_axi_host_dma_arlock,
    input  wire [3:0]    s_axi_host_dma_arcache,
    input  wire [2:0]    s_axi_host_dma_arprot,
    input  wire [3:0]    s_axi_host_dma_arqos,
    input  wire          s_axi_host_dma_arvalid,
    output wire          s_axi_host_dma_arready,
    input  wire [255:0]  s_axi_host_dma_wdata,
    input  wire [31:0]   s_axi_host_dma_wstrb,
    input  wire          s_axi_host_dma_wlast,
    input  wire          s_axi_host_dma_wvalid,
    output wire          s_axi_host_dma_wready,
    output wire [7:0]    s_axi_host_dma_bid,
    output wire [1:0]    s_axi_host_dma_bresp,
    output wire          s_axi_host_dma_bvalid,
    input  wire          s_axi_host_dma_bready,
    output wire [7:0]    s_axi_host_dma_rid,
    output wire [255:0]  s_axi_host_dma_rdata,
    output wire [1:0]    s_axi_host_dma_rresp,
    output wire          s_axi_host_dma_rlast,
    output wire          s_axi_host_dma_rvalid,
    input  wire          s_axi_host_dma_rready
);

    // [KNOWN] Internal CPU buses and control signals.

    // Real SmartConnect MI has no ID; upstream CPU/host IDs are restored inside it.
    // The existing DDR serialization boundary therefore uses a constant local ID0.
    wire [33:0] ddr_bus_awaddr;
    wire [7:0] ddr_bus_awlen;
    wire [2:0] ddr_bus_awsize;
    wire [1:0] ddr_bus_awburst;
    wire ddr_bus_awlock;
    wire [3:0] ddr_bus_awcache;
    wire [2:0] ddr_bus_awprot;
    wire [3:0] ddr_bus_awqos;
    wire ddr_bus_awvalid;
    wire ddr_bus_awready;
    wire [33:0] ddr_bus_araddr;
    wire [7:0] ddr_bus_arlen;
    wire [2:0] ddr_bus_arsize;
    wire [1:0] ddr_bus_arburst;
    wire ddr_bus_arlock;
    wire [3:0] ddr_bus_arcache;
    wire [2:0] ddr_bus_arprot;
    wire [3:0] ddr_bus_arqos;
    wire ddr_bus_arvalid;
    wire ddr_bus_arready;
    wire [255:0] ddr_bus_wdata;
    wire [31:0] ddr_bus_wstrb;
    wire ddr_bus_wlast;
    wire ddr_bus_wvalid;
    wire ddr_bus_wready;
    wire [1:0] ddr_bus_bresp;
    wire ddr_bus_bvalid;
    wire ddr_bus_bready;
    wire [255:0] ddr_bus_rdata;
    wire [1:0] ddr_bus_rresp;
    wire ddr_bus_rlast;
    wire ddr_bus_rvalid;
    wire ddr_bus_rready;
    wire ctrl_aresetn;
    wire data_aresetn;
    wire data_arstn;
    wire cpu_block;
    wire rearm_required;
    wire cpu_reset;
    wire cpu_hold;
    wire uart_irq;
    wire [31:0] boot_address;
    wire [47:0] reset_vector;
    wire [63:0] ext_intrs;
    wire cpu_io_awready;
    wire cpu_io_awvalid;
    wire [1:0] cpu_io_awid;
    wire [30:0] cpu_io_awaddr;
    wire [7:0] cpu_io_awlen;
    wire [2:0] cpu_io_awsize;
    wire [1:0] cpu_io_awburst;
    wire cpu_io_awlock;
    wire [3:0] cpu_io_awcache;
    wire [2:0] cpu_io_awprot;
    wire [3:0] cpu_io_awqos;
    wire cpu_io_wready;
    wire cpu_io_wvalid;
    wire [63:0] cpu_io_wdata;
    wire [7:0] cpu_io_wstrb;
    wire cpu_io_wlast;
    wire cpu_io_bready;
    wire cpu_io_bvalid;
    wire [1:0] cpu_io_bid;
    wire [1:0] cpu_io_bresp;
    wire cpu_io_arready;
    wire cpu_io_arvalid;
    wire [1:0] cpu_io_arid;
    wire [30:0] cpu_io_araddr;
    wire [7:0] cpu_io_arlen;
    wire [2:0] cpu_io_arsize;
    wire [1:0] cpu_io_arburst;
    wire cpu_io_arlock;
    wire [3:0] cpu_io_arcache;
    wire [2:0] cpu_io_arprot;
    wire [3:0] cpu_io_arqos;
    wire cpu_io_rready;
    wire cpu_io_rvalid;
    wire [1:0] cpu_io_rid;
    wire [63:0] cpu_io_rdata;
    wire [1:0] cpu_io_rresp;
    wire cpu_io_rlast;
    wire cpu_mem_awready;
    wire cpu_mem_awvalid;
    wire [13:0] cpu_mem_awid;
    wire [47:0] cpu_mem_awaddr;
    wire [7:0] cpu_mem_awlen;
    wire [2:0] cpu_mem_awsize;
    wire [1:0] cpu_mem_awburst;
    wire cpu_mem_awlock;
    wire [3:0] cpu_mem_awcache;
    wire [2:0] cpu_mem_awprot;
    wire [3:0] cpu_mem_awqos;
    wire cpu_mem_wready;
    wire cpu_mem_wvalid;
    wire [255:0] cpu_mem_wdata;
    wire [31:0] cpu_mem_wstrb;
    wire cpu_mem_wlast;
    wire cpu_mem_bready;
    wire cpu_mem_bvalid;
    wire [13:0] cpu_mem_bid;
    wire [1:0] cpu_mem_bresp;
    wire cpu_mem_arready;
    wire cpu_mem_arvalid;
    wire [13:0] cpu_mem_arid;
    wire [47:0] cpu_mem_araddr;
    wire [7:0] cpu_mem_arlen;
    wire [2:0] cpu_mem_arsize;
    wire [1:0] cpu_mem_arburst;
    wire cpu_mem_arlock;
    wire [3:0] cpu_mem_arcache;
    wire [2:0] cpu_mem_arprot;
    wire [3:0] cpu_mem_arqos;
    wire cpu_mem_rready;
    wire cpu_mem_rvalid;
    wire [13:0] cpu_mem_rid;
    wire [255:0] cpu_mem_rdata;
    wire [1:0] cpu_mem_rresp;
    wire cpu_mem_rlast;
    wire jtag_tck;
    wire jtag_tms;
    wire jtag_tdi;
    wire jtag_tdo_data;
    wire jtag_tdo_driven;
    wire jtag_reset;
    wire [10:0] jtag_mfr_id;
    wire [15:0] jtag_part_number;
    wire [3:0] jtag_version;

    // [KNOWN] Separate control and data reset islands. Each reset conditioner
    // provides three synchronization stages and at least 16 asserted cycles.
    airan_reset_sync u_ctrl_reset (
        .clk                                  (i_clk),
        .arstn                                (i_rstn),
        .resetn                               (ctrl_aresetn)
    );
    airan_reset_coordinator u_reset_coordinator (
        .clk                                  (i_clk),
        .ctrl_aresetn                         (ctrl_aresetn),
        .cpu_hold                             (cpu_hold),
        .ddr_calib_done                        (i_ddr_calib_done),
        .data_aresetn                         (data_aresetn),
        .data_ready                           (i_data_ready),
        .data_arstn                           (data_arstn),
        .cpu_block                            (cpu_block),
        .rearm_required                       (rearm_required)
    );
    airan_reset_sync u_data_reset (
        .clk                                  (i_clk),
        .arstn                                (data_arstn),
        .resetn                               (data_aresetn)
    );
    assign o_ctrl_aresetn = ctrl_aresetn;
    assign o_data_aresetn = data_aresetn;
    assign o_cpu_rearm_required = rearm_required;
    assign o_cpu_reset = cpu_reset;

    // [KNOWN] The CPU remains reset until the data fabric/endpoints are ready
    // and the host has explicitly authorized release. A rising cpu_hold also
    // resets the entire data-plane AXI island, not just the CPU.
    airan_reset_ctrl u_cpu_reset (
        .clk                                  (i_clk),
        .system_aresetn                       (data_aresetn),
        .cpu_hold                             (cpu_block),
        .memory_ready                         (i_data_ready),
        .cpu_reset                            (cpu_reset)
    );
    airan_reset_vector u_reset_vector (
        .boot_address                         (boot_address),
        .rst_vec                              (reset_vector)
    );
    // [KNOWN] PLIC: UART=4, business Ethernet=16, USRP Ethernet=17, USB=18.
    airan_irq_map u_irq_map (
        .uart_irq                             (uart_irq),
        .eth_business_irq                     (1'b0),
        .eth_usrp_irq                         (1'b0),
        .usb_host_irq                         (1'b0),
        .platform_irq                         ({29'b0, rc_irq_sync}),
        .ext_intrs                            (ext_intrs)
    );

    // [KNOWN] Real XiangShan CPU instance. Empty trace output connections are
    // intentionally unobserved debug outputs, not fabricated responses.
    xstop_wrapper u_cpu (
        .clk                                  (i_clk),
        .rst                                  (cpu_reset),
        .rtc_clk                              (i_rtc_clk),
        .peripheral_awready                   (cpu_io_awready),
        .peripheral_awvalid                   (cpu_io_awvalid),
        .peripheral_awid                      (cpu_io_awid),
        .peripheral_awaddr                    (cpu_io_awaddr),
        .peripheral_awlen                     (cpu_io_awlen),
        .peripheral_awsize                    (cpu_io_awsize),
        .peripheral_awburst                   (cpu_io_awburst),
        .peripheral_awlock                    (cpu_io_awlock),
        .peripheral_awcache                   (cpu_io_awcache),
        .peripheral_awprot                    (cpu_io_awprot),
        .peripheral_awqos                     (cpu_io_awqos),
        .peripheral_wready                    (cpu_io_wready),
        .peripheral_wvalid                    (cpu_io_wvalid),
        .peripheral_wdata                     (cpu_io_wdata),
        .peripheral_wstrb                     (cpu_io_wstrb),
        .peripheral_wlast                     (cpu_io_wlast),
        .peripheral_bready                    (cpu_io_bready),
        .peripheral_bvalid                    (cpu_io_bvalid),
        .peripheral_bid                       (cpu_io_bid),
        .peripheral_bresp                     (cpu_io_bresp),
        .peripheral_arready                   (cpu_io_arready),
        .peripheral_arvalid                   (cpu_io_arvalid),
        .peripheral_arid                      (cpu_io_arid),
        .peripheral_araddr                    (cpu_io_araddr),
        .peripheral_arlen                     (cpu_io_arlen),
        .peripheral_arsize                    (cpu_io_arsize),
        .peripheral_arburst                   (cpu_io_arburst),
        .peripheral_arlock                    (cpu_io_arlock),
        .peripheral_arcache                   (cpu_io_arcache),
        .peripheral_arprot                    (cpu_io_arprot),
        .peripheral_arqos                     (cpu_io_arqos),
        .peripheral_rready                    (cpu_io_rready),
        .peripheral_rvalid                    (cpu_io_rvalid),
        .peripheral_rid                       (cpu_io_rid),
        .peripheral_rdata                     (cpu_io_rdata),
        .peripheral_rresp                     (cpu_io_rresp),
        .peripheral_rlast                     (cpu_io_rlast),
        .memory_awready                       (cpu_mem_awready),
        .memory_awvalid                       (cpu_mem_awvalid),
        .memory_awid                          (cpu_mem_awid),
        .memory_awaddr                        (cpu_mem_awaddr),
        .memory_awlen                         (cpu_mem_awlen),
        .memory_awsize                        (cpu_mem_awsize),
        .memory_awburst                       (cpu_mem_awburst),
        .memory_awlock                        (cpu_mem_awlock),
        .memory_awcache                       (cpu_mem_awcache),
        .memory_awprot                        (cpu_mem_awprot),
        .memory_awqos                         (cpu_mem_awqos),
        .memory_wready                        (cpu_mem_wready),
        .memory_wvalid                        (cpu_mem_wvalid),
        .memory_wdata                         (cpu_mem_wdata),
        .memory_wstrb                         (cpu_mem_wstrb),
        .memory_wlast                         (cpu_mem_wlast),
        .memory_bready                        (cpu_mem_bready),
        .memory_bvalid                        (cpu_mem_bvalid),
        .memory_bid                           (cpu_mem_bid),
        .memory_bresp                         (cpu_mem_bresp),
        .memory_arready                       (cpu_mem_arready),
        .memory_arvalid                       (cpu_mem_arvalid),
        .memory_arid                          (cpu_mem_arid),
        .memory_araddr                        (cpu_mem_araddr),
        .memory_arlen                         (cpu_mem_arlen),
        .memory_arsize                        (cpu_mem_arsize),
        .memory_arburst                       (cpu_mem_arburst),
        .memory_arlock                        (cpu_mem_arlock),
        .memory_arcache                       (cpu_mem_arcache),
        .memory_arprot                        (cpu_mem_arprot),
        .memory_arqos                         (cpu_mem_arqos),
        .memory_rready                        (cpu_mem_rready),
        .memory_rvalid                        (cpu_mem_rvalid),
        .memory_rid                           (cpu_mem_rid),
        .memory_rdata                         (cpu_mem_rdata),
        .memory_rresp                         (cpu_mem_rresp),
        .memory_rlast                         (cpu_mem_rlast),
        .jtag_tck                             (jtag_tck),
        .jtag_tms                             (jtag_tms),
        .jtag_tdi                             (jtag_tdi),
        .jtag_tdo_data                        (jtag_tdo_data),
        .jtag_tdo_driven                      (jtag_tdo_driven),
        .jtag_reset                           (jtag_reset),
        .jtag_mfr_id                          (jtag_mfr_id),
        .jtag_part_number                     (jtag_part_number),
        .jtag_version                         (jtag_version),
        .riscv_halt                           (o_cpu_halted),
        .riscv_critical_error                 (o_cpu_critical_error),
        .trace_cause                          (),
        .trace_tval                           (),
        .trace_priv                           (),
        .trace_mstatus                        (),
        .trace_valid                          (),
        .trace_iaddr                          (),
        .trace_itype                          (),
        .trace_iretire                        (),
        .trace_ilastsize                      (),
        .rst_vec                              (reset_vector),
        .ext_intrs                            (ext_intrs)
    );

    // [GENERATED-IP] Boot RAM + UARTs + JTAG + GPIO + AXI interconnect.
    // This module must be generated from the real AMD IP catalog, with CPU
    // RTL kept outside the BD. Do not substitute an empty/zero-driving stub.
    // DDR PHY clock crossing is a separate real IP dependency downstream.
    // This adapter runs in i_clk and shares the coordinated data AXI reset.
    airan_axi_id_serial u_ddr_id_adapter (
        .aclk (i_clk),
        .aresetn (data_aresetn),
        .s_awid (17'b0),
        .s_awaddr (ddr_bus_awaddr),
        .s_awlen (ddr_bus_awlen),
        .s_awsize (ddr_bus_awsize),
        .s_awburst (ddr_bus_awburst),
        .s_awlock (ddr_bus_awlock),
        .s_awcache (ddr_bus_awcache),
        .s_awprot (ddr_bus_awprot),
        .s_awqos (ddr_bus_awqos),
        .s_awvalid (ddr_bus_awvalid),
        .s_awready (ddr_bus_awready),
        .s_arid (17'b0),
        .s_araddr (ddr_bus_araddr),
        .s_arlen (ddr_bus_arlen),
        .s_arsize (ddr_bus_arsize),
        .s_arburst (ddr_bus_arburst),
        .s_arlock (ddr_bus_arlock),
        .s_arcache (ddr_bus_arcache),
        .s_arprot (ddr_bus_arprot),
        .s_arqos (ddr_bus_arqos),
        .s_arvalid (ddr_bus_arvalid),
        .s_arready (ddr_bus_arready),
        .s_wdata (ddr_bus_wdata),
        .s_wstrb (ddr_bus_wstrb),
        .s_wlast (ddr_bus_wlast),
        .s_wvalid (ddr_bus_wvalid),
        .s_wready (ddr_bus_wready),
        .s_bid (),
        .s_bresp (ddr_bus_bresp),
        .s_bvalid (ddr_bus_bvalid),
        .s_bready (ddr_bus_bready),
        .s_rid (),
        .s_rdata (ddr_bus_rdata),
        .s_rresp (ddr_bus_rresp),
        .s_rlast (ddr_bus_rlast),
        .s_rvalid (ddr_bus_rvalid),
        .s_rready (ddr_bus_rready),
        .m_awid (m_axi_ddr_awid),
        .m_awaddr (m_axi_ddr_awaddr),
        .m_awlen (m_axi_ddr_awlen),
        .m_awsize (m_axi_ddr_awsize),
        .m_awburst (m_axi_ddr_awburst),
        .m_awlock (m_axi_ddr_awlock),
        .m_awcache (m_axi_ddr_awcache),
        .m_awprot (m_axi_ddr_awprot),
        .m_awqos (m_axi_ddr_awqos),
        .m_awvalid (m_axi_ddr_awvalid),
        .m_awready (m_axi_ddr_awready),
        .m_arid (m_axi_ddr_arid),
        .m_araddr (m_axi_ddr_araddr),
        .m_arlen (m_axi_ddr_arlen),
        .m_arsize (m_axi_ddr_arsize),
        .m_arburst (m_axi_ddr_arburst),
        .m_arlock (m_axi_ddr_arlock),
        .m_arcache (m_axi_ddr_arcache),
        .m_arprot (m_axi_ddr_arprot),
        .m_arqos (m_axi_ddr_arqos),
        .m_arvalid (m_axi_ddr_arvalid),
        .m_arready (m_axi_ddr_arready),
        .m_wdata (m_axi_ddr_wdata),
        .m_wstrb (m_axi_ddr_wstrb),
        .m_wlast (m_axi_ddr_wlast),
        .m_wvalid (m_axi_ddr_wvalid),
        .m_wready (m_axi_ddr_wready),
        .m_bid (m_axi_ddr_bid),
        .m_bresp (m_axi_ddr_bresp),
        .m_bvalid (m_axi_ddr_bvalid),
        .m_bready (m_axi_ddr_bready),
        .m_rid (m_axi_ddr_rid),
        .m_rdata (m_axi_ddr_rdata),
        .m_rresp (m_axi_ddr_rresp),
        .m_rlast (m_axi_ddr_rlast),
        .m_rvalid (m_axi_ddr_rvalid),
        .m_rready (m_axi_ddr_rready)
    );

    wire rc_misc_irq, rc_msi0_irq, rc_msi1_irq;
    (* ASYNC_REG = "TRUE" *) reg [2:0] rc_irq_meta, rc_irq_sync;
    always @(posedge i_clk) begin
        if (!o_data_aresetn) begin
            rc_irq_meta <= 3'b000;
            rc_irq_sync <= 3'b000;
        end else begin
            rc_irq_meta <= {rc_msi1_irq, rc_msi0_irq, rc_misc_irq};
            rc_irq_sync <= rc_irq_meta;
        end
    end
    airan_peripherals_bd_wrapper u_peripherals (
        .pcie_refclk_clk_p(pcie_refclk_clk_p),
        .pcie_refclk_clk_n(pcie_refclk_clk_n),
        .pcie_mgt_grx_p(pcie_mgt_grx_p),
        .pcie_mgt_grx_n(pcie_mgt_grx_n),
        .pcie_mgt_gtx_p(pcie_mgt_gtx_p),
        .pcie_mgt_gtx_n(pcie_mgt_gtx_n),
        .rc_misc_irq(rc_misc_irq),
        .rc_msi0_irq(rc_msi0_irq),
        .rc_msi1_irq(rc_msi1_irq),
        .uart_rx                              (i_uart_rx),
        .uart_tx                              (o_uart_tx),
        .aclk                                 (i_clk),
        .ctrl_aresetn                       (ctrl_aresetn),
        .data_aresetn                       (data_aresetn),
        .cpu_hold                             (cpu_hold),
        .boot_address                         (boot_address),
        .uart_irq                             (uart_irq),
        .s_axi_ctrl_awaddr                    (s_axi_ctrl_awaddr),
        .s_axi_ctrl_awprot                    (s_axi_ctrl_awprot),
        .s_axi_ctrl_awvalid                   (s_axi_ctrl_awvalid),
        .s_axi_ctrl_awready                   (s_axi_ctrl_awready),
        .s_axi_ctrl_araddr                    (s_axi_ctrl_araddr),
        .s_axi_ctrl_arprot                    (s_axi_ctrl_arprot),
        .s_axi_ctrl_arvalid                   (s_axi_ctrl_arvalid),
        .s_axi_ctrl_arready                   (s_axi_ctrl_arready),
        .s_axi_ctrl_wdata                     (s_axi_ctrl_wdata),
        .s_axi_ctrl_wstrb                     (s_axi_ctrl_wstrb),
        .s_axi_ctrl_wvalid                    (s_axi_ctrl_wvalid),
        .s_axi_ctrl_wready                    (s_axi_ctrl_wready),
        .s_axi_ctrl_bresp                     (s_axi_ctrl_bresp),
        .s_axi_ctrl_bvalid                    (s_axi_ctrl_bvalid),
        .s_axi_ctrl_bready                    (s_axi_ctrl_bready),
        .s_axi_ctrl_rdata                     (s_axi_ctrl_rdata),
        .s_axi_ctrl_rresp                     (s_axi_ctrl_rresp),
        .s_axi_ctrl_rvalid                    (s_axi_ctrl_rvalid),
        .s_axi_ctrl_rready                    (s_axi_ctrl_rready),
        .m_axi_ddr_awaddr                     (ddr_bus_awaddr),
        .m_axi_ddr_awlen                      (ddr_bus_awlen),
        .m_axi_ddr_awsize                     (ddr_bus_awsize),
        .m_axi_ddr_awburst                    (ddr_bus_awburst),
        .m_axi_ddr_awlock                     (ddr_bus_awlock),
        .m_axi_ddr_awcache                    (ddr_bus_awcache),
        .m_axi_ddr_awprot                     (ddr_bus_awprot),
        .m_axi_ddr_awqos                      (ddr_bus_awqos),
        .m_axi_ddr_awvalid                    (ddr_bus_awvalid),
        .m_axi_ddr_awready                    (ddr_bus_awready),
        .m_axi_ddr_araddr                     (ddr_bus_araddr),
        .m_axi_ddr_arlen                      (ddr_bus_arlen),
        .m_axi_ddr_arsize                     (ddr_bus_arsize),
        .m_axi_ddr_arburst                    (ddr_bus_arburst),
        .m_axi_ddr_arlock                     (ddr_bus_arlock),
        .m_axi_ddr_arcache                    (ddr_bus_arcache),
        .m_axi_ddr_arprot                     (ddr_bus_arprot),
        .m_axi_ddr_arqos                      (ddr_bus_arqos),
        .m_axi_ddr_arvalid                    (ddr_bus_arvalid),
        .m_axi_ddr_arready                    (ddr_bus_arready),
        .m_axi_ddr_wdata                      (ddr_bus_wdata),
        .m_axi_ddr_wstrb                      (ddr_bus_wstrb),
        .m_axi_ddr_wlast                      (ddr_bus_wlast),
        .m_axi_ddr_wvalid                     (ddr_bus_wvalid),
        .m_axi_ddr_wready                     (ddr_bus_wready),
        .m_axi_ddr_bresp                      (ddr_bus_bresp),
        .m_axi_ddr_bvalid                     (ddr_bus_bvalid),
        .m_axi_ddr_bready                     (ddr_bus_bready),
        .m_axi_ddr_rdata                      (ddr_bus_rdata),
        .m_axi_ddr_rresp                      (ddr_bus_rresp),
        .m_axi_ddr_rlast                      (ddr_bus_rlast),
        .m_axi_ddr_rvalid                     (ddr_bus_rvalid),
        .m_axi_ddr_rready                     (ddr_bus_rready),
        .s_axi_host_dma_awid                  (s_axi_host_dma_awid),
        .s_axi_host_dma_awaddr                (s_axi_host_dma_awaddr),
        .s_axi_host_dma_awlen                 (s_axi_host_dma_awlen),
        .s_axi_host_dma_awsize                (s_axi_host_dma_awsize),
        .s_axi_host_dma_awburst               (s_axi_host_dma_awburst),
        .s_axi_host_dma_awlock                (s_axi_host_dma_awlock),
        .s_axi_host_dma_awcache               (s_axi_host_dma_awcache),
        .s_axi_host_dma_awprot                (s_axi_host_dma_awprot),
        .s_axi_host_dma_awqos                 (s_axi_host_dma_awqos),
        .s_axi_host_dma_awvalid               (s_axi_host_dma_awvalid),
        .s_axi_host_dma_awready               (s_axi_host_dma_awready),
        .s_axi_host_dma_arid                  (s_axi_host_dma_arid),
        .s_axi_host_dma_araddr                (s_axi_host_dma_araddr),
        .s_axi_host_dma_arlen                 (s_axi_host_dma_arlen),
        .s_axi_host_dma_arsize                (s_axi_host_dma_arsize),
        .s_axi_host_dma_arburst               (s_axi_host_dma_arburst),
        .s_axi_host_dma_arlock                (s_axi_host_dma_arlock),
        .s_axi_host_dma_arcache               (s_axi_host_dma_arcache),
        .s_axi_host_dma_arprot                (s_axi_host_dma_arprot),
        .s_axi_host_dma_arqos                 (s_axi_host_dma_arqos),
        .s_axi_host_dma_arvalid               (s_axi_host_dma_arvalid),
        .s_axi_host_dma_arready               (s_axi_host_dma_arready),
        .s_axi_host_dma_wdata                 (s_axi_host_dma_wdata),
        .s_axi_host_dma_wstrb                 (s_axi_host_dma_wstrb),
        .s_axi_host_dma_wlast                 (s_axi_host_dma_wlast),
        .s_axi_host_dma_wvalid                (s_axi_host_dma_wvalid),
        .s_axi_host_dma_wready                (s_axi_host_dma_wready),
        .s_axi_host_dma_bid                   (s_axi_host_dma_bid),
        .s_axi_host_dma_bresp                 (s_axi_host_dma_bresp),
        .s_axi_host_dma_bvalid                (s_axi_host_dma_bvalid),
        .s_axi_host_dma_bready                (s_axi_host_dma_bready),
        .s_axi_host_dma_rid                   (s_axi_host_dma_rid),
        .s_axi_host_dma_rdata                 (s_axi_host_dma_rdata),
        .s_axi_host_dma_rresp                 (s_axi_host_dma_rresp),
        .s_axi_host_dma_rlast                 (s_axi_host_dma_rlast),
        .s_axi_host_dma_rvalid                (s_axi_host_dma_rvalid),
        .s_axi_host_dma_rready                (s_axi_host_dma_rready),
        .s_axi_cpu_io_awready                 (cpu_io_awready),
        .s_axi_cpu_io_awvalid                 (cpu_io_awvalid),
        .s_axi_cpu_io_awid                    (cpu_io_awid),
        .s_axi_cpu_io_awaddr                  (cpu_io_awaddr),
        .s_axi_cpu_io_awlen                   (cpu_io_awlen),
        .s_axi_cpu_io_awsize                  (cpu_io_awsize),
        .s_axi_cpu_io_awburst                 (cpu_io_awburst),
        .s_axi_cpu_io_awlock                  (cpu_io_awlock),
        .s_axi_cpu_io_awcache                 (cpu_io_awcache),
        .s_axi_cpu_io_awprot                  (cpu_io_awprot),
        .s_axi_cpu_io_awqos                   (cpu_io_awqos),
        .s_axi_cpu_io_wready                  (cpu_io_wready),
        .s_axi_cpu_io_wvalid                  (cpu_io_wvalid),
        .s_axi_cpu_io_wdata                   (cpu_io_wdata),
        .s_axi_cpu_io_wstrb                   (cpu_io_wstrb),
        .s_axi_cpu_io_wlast                   (cpu_io_wlast),
        .s_axi_cpu_io_bready                  (cpu_io_bready),
        .s_axi_cpu_io_bvalid                  (cpu_io_bvalid),
        .s_axi_cpu_io_bid                     (cpu_io_bid),
        .s_axi_cpu_io_bresp                   (cpu_io_bresp),
        .s_axi_cpu_io_arready                 (cpu_io_arready),
        .s_axi_cpu_io_arvalid                 (cpu_io_arvalid),
        .s_axi_cpu_io_arid                    (cpu_io_arid),
        .s_axi_cpu_io_araddr                  (cpu_io_araddr),
        .s_axi_cpu_io_arlen                   (cpu_io_arlen),
        .s_axi_cpu_io_arsize                  (cpu_io_arsize),
        .s_axi_cpu_io_arburst                 (cpu_io_arburst),
        .s_axi_cpu_io_arlock                  (cpu_io_arlock),
        .s_axi_cpu_io_arcache                 (cpu_io_arcache),
        .s_axi_cpu_io_arprot                  (cpu_io_arprot),
        .s_axi_cpu_io_arqos                   (cpu_io_arqos),
        .s_axi_cpu_io_rready                  (cpu_io_rready),
        .s_axi_cpu_io_rvalid                  (cpu_io_rvalid),
        .s_axi_cpu_io_rid                     (cpu_io_rid),
        .s_axi_cpu_io_rdata                   (cpu_io_rdata),
        .s_axi_cpu_io_rresp                   (cpu_io_rresp),
        .s_axi_cpu_io_rlast                   (cpu_io_rlast),
        .s_axi_cpu_mem_awready                (cpu_mem_awready),
        .s_axi_cpu_mem_awvalid                (cpu_mem_awvalid),
        .s_axi_cpu_mem_awid                   (cpu_mem_awid),
        .s_axi_cpu_mem_awaddr                 (cpu_mem_awaddr),
        .s_axi_cpu_mem_awlen                  (cpu_mem_awlen),
        .s_axi_cpu_mem_awsize                 (cpu_mem_awsize),
        .s_axi_cpu_mem_awburst                (cpu_mem_awburst),
        .s_axi_cpu_mem_awlock                 (cpu_mem_awlock),
        .s_axi_cpu_mem_awcache                (cpu_mem_awcache),
        .s_axi_cpu_mem_awprot                 (cpu_mem_awprot),
        .s_axi_cpu_mem_awqos                  (cpu_mem_awqos),
        .s_axi_cpu_mem_wready                 (cpu_mem_wready),
        .s_axi_cpu_mem_wvalid                 (cpu_mem_wvalid),
        .s_axi_cpu_mem_wdata                  (cpu_mem_wdata),
        .s_axi_cpu_mem_wstrb                  (cpu_mem_wstrb),
        .s_axi_cpu_mem_wlast                  (cpu_mem_wlast),
        .s_axi_cpu_mem_bready                 (cpu_mem_bready),
        .s_axi_cpu_mem_bvalid                 (cpu_mem_bvalid),
        .s_axi_cpu_mem_bid                    (cpu_mem_bid),
        .s_axi_cpu_mem_bresp                  (cpu_mem_bresp),
        .s_axi_cpu_mem_arready                (cpu_mem_arready),
        .s_axi_cpu_mem_arvalid                (cpu_mem_arvalid),
        .s_axi_cpu_mem_arid                   (cpu_mem_arid),
        .s_axi_cpu_mem_araddr                 (cpu_mem_araddr),
        .s_axi_cpu_mem_arlen                  (cpu_mem_arlen),
        .s_axi_cpu_mem_arsize                 (cpu_mem_arsize),
        .s_axi_cpu_mem_arburst                (cpu_mem_arburst),
        .s_axi_cpu_mem_arlock                 (cpu_mem_arlock),
        .s_axi_cpu_mem_arcache                (cpu_mem_arcache),
        .s_axi_cpu_mem_arprot                 (cpu_mem_arprot),
        .s_axi_cpu_mem_arqos                  (cpu_mem_arqos),
        .s_axi_cpu_mem_rready                 (cpu_mem_rready),
        .s_axi_cpu_mem_rvalid                 (cpu_mem_rvalid),
        .s_axi_cpu_mem_rid                    (cpu_mem_rid),
        .s_axi_cpu_mem_rdata                  (cpu_mem_rdata),
        .s_axi_cpu_mem_rresp                  (cpu_mem_rresp),
        .s_axi_cpu_mem_rlast                  (cpu_mem_rlast),
        .jtag_tck                             (jtag_tck),
        .jtag_tms                             (jtag_tms),
        .jtag_tdi                             (jtag_tdi),
        .jtag_tdo_data                        (jtag_tdo_data),
        .jtag_tdo_driven                      (jtag_tdo_driven),
        .jtag_reset                           (jtag_reset),
        .jtag_mfr_id                          (jtag_mfr_id),
        .jtag_part_number                     (jtag_part_number),
        .jtag_version                         (jtag_version)
    );
endmodule
`default_nettype wire
