// CPU release is sequenced after the coordinated data-plane reset. A CPU
// reset request must also reach airan_reset_coordinator; never connect this
// helper directly to a live AXI master as an independent reset mechanism.
module airan_reset_ctrl (
    input wire clk,
    input wire system_aresetn,
    input wire cpu_hold,
    input wire memory_ready,
    output wire cpu_reset
);
    wire hold_async = ~system_aresetn | cpu_hold | ~memory_ready;
    (* ASYNC_REG = "TRUE" *) reg [2:0] release_pipe = 3'b111;
    always @(posedge clk or posedge hold_async)
        if (hold_async) release_pipe <= 3'b111;
        else release_pipe <= {release_pipe[1:0], 1'b0};
    assign cpu_reset = release_pipe[2];
endmodule

// XiangShan ext_intrs[0] corresponds to external PLIC source 1.
// Preserve the original proto.tcl UART assignment: bit 3 -> PLIC IRQ 4.
module airan_irq_map (
    input wire uart_irq,
    input wire eth_business_irq,
    input wire eth_usrp_irq,
    input wire usb_host_irq,
    input wire [31:0] platform_irq,
    output wire [63:0] ext_intrs
);
    assign ext_intrs = {platform_irq, 14'b0, usb_host_irq, eth_usrp_irq,
                       eth_business_irq, 11'b0, uart_irq, 3'b0};
endmodule

module airan_reset_vector (
    input wire [31:0] boot_address,
    output wire [47:0] rst_vec
);
    assign rst_vec = {16'b0, boot_address};
endmodule

// Common reset conditioner for both AXI domains. Assertion is asynchronous.
// After the request is removed, synchronize it for three cycles, then hold
// reset for 16 further cycles. A short request cannot become a short AXI reset.
module airan_reset_sync (
    input wire clk,
    input wire arstn,
    output wire resetn
);
    (* ASYNC_REG = "TRUE" *) reg [2:0] request_sync = 3'b000;
    reg [4:0] hold_count = 5'd0;
    reg released = 1'b0;
    // Only the synchronizer sees the asynchronous request. Its release is
    // delayed by three destination clocks; the pulse-width counter therefore
    // sees a reset which deasserts synchronously, never raw DDR UI status.
    always @(posedge clk or negedge arstn) begin
        if (!arstn) request_sync <= 3'b000;
        else request_sync <= {request_sync[1:0], 1'b1};
    end
    always @(posedge clk or negedge request_sync[2]) begin
        if (!request_sync[2]) begin
            hold_count <= 5'd0;
            released <= 1'b0;
        end else if (hold_count < 5'd16) begin
            hold_count <= hold_count + 5'd1;
            released <= 1'b0;
        end else begin
            released <= 1'b1;
        end
    end
    assign resetn = released;
endmodule

// Coordinate hard resets of the complete data-plane AXI reset island.
// ctrl_aresetn is independent: host GPIO/JTAG/Boot-RAM control remains usable.
// cpu_hold rising requests ONE data-plane reset; keeping cpu_hold high does
// not hold the data interconnect in reset indefinitely. This permits loading
// DDR through host DMA before releasing the CPU.
//
// ddr_calib_done is PHY calibration status INDEPENDENT of AXI data reset.
// data_ready is aggregate post-reset initialization status, NOT an AND of
// AXI READY handshake pins. It may be low during data reset and startup.
module airan_reset_coordinator (
    input wire clk,
    input wire ctrl_aresetn,
    input wire cpu_hold,
    input wire ddr_calib_done,
    input wire data_aresetn,
    input wire data_ready,
    output wire data_arstn,
    output wire cpu_block,
    output wire rearm_required
);
    reg hold_previous = 1'b1;
    (* ASYNC_REG = "TRUE" *) reg [1:0] calibration_sync = 2'b00;
    reg calibration_seen = 1'b0;
    reg endpoint_seen = 1'b0;
    reg rearm_hold = 1'b1;
    reg recovery_ack = 1'b0;

    wire software_reset_request = cpu_hold & ~hold_previous;
    wire calibration_fault = calibration_seen & ~ddr_calib_done;
    // Do not gate this with data_aresetn: that would make an asynchronous
    // self-clearing reset pulse through the reset output. endpoint_seen is
    // cleared synchronously after reset assertion, holding this request for
    // a full clock when the documented synchronous data_ready input falls.
    wire endpoint_fault = endpoint_seen & ~data_ready;
    wire rearm_async = ~ctrl_aresetn | calibration_fault |
                       endpoint_fault | software_reset_request;
    wire release_authorized = recovery_ack & ~cpu_hold &
                              calibration_sync[1] & ddr_calib_done &
                              data_aresetn & data_ready;

    always @(posedge clk or negedge ctrl_aresetn) begin
        if (!ctrl_aresetn) begin
            hold_previous <= 1'b1;
            calibration_sync <= 2'b00;
            calibration_seen <= 1'b0;
            endpoint_seen <= 1'b0;
        end else begin
            hold_previous <= cpu_hold;
            calibration_sync <= {calibration_sync[0], ddr_calib_done};
            if (calibration_sync[1]) calibration_seen <= 1'b1;
            if (!data_aresetn) endpoint_seen <= 1'b0;
            else if (data_ready) endpoint_seen <= 1'b1;
        end
    end

    // Asynchronously capture faults even when a short readiness loss has
    // ended by the next clock. Fault recovery cannot silently restart a CPU
    // whose DDR contents or peripheral state may have been lost.
    always @(posedge clk or posedge rearm_async) begin
        if (rearm_async) begin
            rearm_hold <= 1'b1;
            recovery_ack <= 1'b0;
        end else begin
            if (cpu_hold) recovery_ack <= 1'b1;
            else if (release_authorized) recovery_ack <= 1'b0;
            if (release_authorized) rearm_hold <= 1'b0;
        end
    end

    assign data_arstn = ctrl_aresetn & ddr_calib_done &
                        calibration_sync[1] & ~software_reset_request &
                        ~endpoint_fault;
    assign cpu_block = cpu_hold | rearm_hold;
    assign rearm_required = rearm_hold;
endmodule
