// Hold the PCIe expansion card in reset for the first 100 ms of the 50 MHz clock.
module airan_rc_perst (
    input  wire clk,
    input  wire resetn,
    output reg  perst_n
);
    reg [22:0] delay_cycles;
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            delay_cycles <= 23'd0;
            perst_n <= 1'b0;
        end else if (delay_cycles == 23'd4999999) begin
            perst_n <= 1'b1;
        end else begin
            delay_cycles <= delay_cycles + 1'b1;
        end
    end
endmodule
