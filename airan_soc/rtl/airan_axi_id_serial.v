// Lossless AXI4 ID serialization, one read and one write burst outstanding.
// No address/data truncation. All downstream IDs are zero; each upstream full
// ID is stored until its response completes. This is a FUNCTIONAL baseline,
// not a high-throughput reorder buffer. Same clock domain on both sides.
// Reset MUST overlap CPU/interconnect/DDR AXI reset; in-flight work is abandoned.
module airan_axi_id_serial #(
 parameter ADDR_W=34, DATA_W=256, SID_W=17, MID_W=6
)(
    input wire aclk,
    input wire aresetn,
    input wire [SID_W-1:0] s_awid,
    input wire [ADDR_W-1:0] s_awaddr,
    input wire [8-1:0] s_awlen,
    input wire [3-1:0] s_awsize,
    input wire [2-1:0] s_awburst,
    input wire s_awlock,
    input wire [4-1:0] s_awcache,
    input wire [3-1:0] s_awprot,
    input wire [4-1:0] s_awqos,
    input wire s_awvalid,
    output wire s_awready,
    input wire [SID_W-1:0] s_arid,
    input wire [ADDR_W-1:0] s_araddr,
    input wire [8-1:0] s_arlen,
    input wire [3-1:0] s_arsize,
    input wire [2-1:0] s_arburst,
    input wire s_arlock,
    input wire [4-1:0] s_arcache,
    input wire [3-1:0] s_arprot,
    input wire [4-1:0] s_arqos,
    input wire s_arvalid,
    output wire s_arready,
    input wire [DATA_W-1:0] s_wdata,
    input wire [DATA_W/8-1:0] s_wstrb,
    input wire s_wlast,
    input wire s_wvalid,
    output wire s_wready,
    output wire [SID_W-1:0] s_bid,
    output wire [2-1:0] s_bresp,
    output wire s_bvalid,
    input wire s_bready,
    output wire [SID_W-1:0] s_rid,
    output wire [DATA_W-1:0] s_rdata,
    output wire [2-1:0] s_rresp,
    output wire s_rlast,
    output wire s_rvalid,
    input wire s_rready,
    output wire [MID_W-1:0] m_awid,
    output wire [ADDR_W-1:0] m_awaddr,
    output wire [8-1:0] m_awlen,
    output wire [3-1:0] m_awsize,
    output wire [2-1:0] m_awburst,
    output wire m_awlock,
    output wire [4-1:0] m_awcache,
    output wire [3-1:0] m_awprot,
    output wire [4-1:0] m_awqos,
    output wire m_awvalid,
    input wire m_awready,
    output wire [MID_W-1:0] m_arid,
    output wire [ADDR_W-1:0] m_araddr,
    output wire [8-1:0] m_arlen,
    output wire [3-1:0] m_arsize,
    output wire [2-1:0] m_arburst,
    output wire m_arlock,
    output wire [4-1:0] m_arcache,
    output wire [3-1:0] m_arprot,
    output wire [4-1:0] m_arqos,
    output wire m_arvalid,
    input wire m_arready,
    output wire [DATA_W-1:0] m_wdata,
    output wire [DATA_W/8-1:0] m_wstrb,
    output wire m_wlast,
    output wire m_wvalid,
    input wire m_wready,
    input wire [MID_W-1:0] m_bid,
    input wire [2-1:0] m_bresp,
    input wire m_bvalid,
    output wire m_bready,
    input wire [MID_W-1:0] m_rid,
    input wire [DATA_W-1:0] m_rdata,
    input wire [2-1:0] m_rresp,
    input wire m_rlast,
    input wire m_rvalid,
    output wire m_rready
);
reg write_active=1'b0, write_data_done=1'b0, read_active=1'b0;
reg [SID_W-1:0] write_id, read_id;
wire write_accept=s_awvalid && s_awready;
wire read_accept=s_arvalid && s_arready;
always @(posedge aclk or negedge aresetn) begin
 if(!aresetn) begin
  write_active<=0;write_data_done<=0;read_active<=0;write_id<=0;read_id<=0;
 end else begin
  if(write_accept) begin write_active<=1;write_data_done<=0;write_id<=s_awid;end
  if(m_wvalid && m_wready && m_wlast) write_data_done<=1;
  if(s_bvalid && s_bready) begin write_active<=0;write_data_done<=0;end
  if(read_accept) begin read_active<=1;read_id<=s_arid;end
  if(s_rvalid && s_rready && s_rlast) read_active<=0;
 end
end
assign m_awid={MID_W{1'b0}};
assign m_arid={MID_W{1'b0}};
assign m_awvalid=aresetn && !write_active && s_awvalid;
assign s_awready=aresetn && !write_active && m_awready;
assign m_arvalid=aresetn && !read_active && s_arvalid;
assign s_arready=aresetn && !read_active && m_arready;
assign m_wvalid=aresetn && write_active && !write_data_done && s_wvalid;
assign s_wready=aresetn && write_active && !write_data_done && m_wready;
assign s_bvalid=aresetn && write_active && write_data_done && m_bvalid;
assign m_bready=aresetn && write_active && write_data_done && s_bready;
assign s_bid=write_id;
assign s_bresp=(m_bid != {MID_W{1'b0}})?2'b10:m_bresp;
assign s_rvalid=aresetn && read_active && m_rvalid;
assign m_rready=aresetn && read_active && s_rready;
assign s_rid=read_id;
assign s_rresp=(m_rid != {MID_W{1'b0}})?2'b10:m_rresp;
assign m_awaddr=s_awaddr;
assign m_awlen=s_awlen;
assign m_awsize=s_awsize;
assign m_awburst=s_awburst;
assign m_awlock=s_awlock;
assign m_awcache=s_awcache;
assign m_awprot=s_awprot;
assign m_awqos=s_awqos;
assign m_araddr=s_araddr;
assign m_arlen=s_arlen;
assign m_arsize=s_arsize;
assign m_arburst=s_arburst;
assign m_arlock=s_arlock;
assign m_arcache=s_arcache;
assign m_arprot=s_arprot;
assign m_arqos=s_arqos;
assign m_wdata=s_wdata;
assign m_wstrb=s_wstrb;
assign m_wlast=s_wlast;
assign s_rdata=m_rdata;
assign s_rlast=m_rlast;
endmodule
