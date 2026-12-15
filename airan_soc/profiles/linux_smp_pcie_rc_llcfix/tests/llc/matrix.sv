`timescale 1ns/1ps
module matrix;
bit clk=0, rst=1; always #5 clk=~clk;
initial begin repeat(5) @(negedge clk); rst=0; end
initial begin #250000; $fatal(1,"TIMEOUT");end
wire done584; check584 u584(clk,rst,done584);
wire done585; check585 u585(clk,rst,done585);
wire done590; check590 u590(clk,rst,done590);
wire done591; check591 u591(clk,rst,done591);
wire done596; check596 u596(clk,rst,done596);
initial begin wait (done584 && done585 && done590 && done591 && done596); #1; $finish; end
endmodule
module check584(input clk,rst,output reg done);
localparam W=32, B=2, N=16;
reg valid=0,wr=0;
reg [11:0] addr=0;
reg [W-1:0] wd;
reg [15:0] mask;
wire ready;
wire [W-1:0] rd;
reg [W-1:0] model[0:7];
reg [W-1:0] expected[0:511];
integer when_due[0:511];
integer head=0,tail=0,errs=0,j,k,idx,i;
integer cyc=0;
always @(posedge clk) cyc<=cyc+1;

wire rv;
SRAMTemplate_584 dut(.clock(clk),.reset(rst),.io_r_req_valid(valid && !wr),.io_w_req_valid(valid && wr),
.io_r_req_bits_setIdx(addr),.io_w_req_bits_setIdx(addr),.io_w_req_bits_waymask(mask),
.io_r_resp_valid(rv),.io_w_req_ready(ready),.io_pwctl_deact(1'b0),.io_pwctl_ret(1'b0),.io_pwctl_stop(1'b0),
.io_r_resp_data_0(rd[0*B+:B]),.io_w_req_bits_data_0(wd[0*B+:B]),
.io_r_resp_data_1(rd[1*B+:B]),.io_w_req_bits_data_1(wd[1*B+:B]),
.io_r_resp_data_2(rd[2*B+:B]),.io_w_req_bits_data_2(wd[2*B+:B]),
.io_r_resp_data_3(rd[3*B+:B]),.io_w_req_bits_data_3(wd[3*B+:B]),
.io_r_resp_data_4(rd[4*B+:B]),.io_w_req_bits_data_4(wd[4*B+:B]),
.io_r_resp_data_5(rd[5*B+:B]),.io_w_req_bits_data_5(wd[5*B+:B]),
.io_r_resp_data_6(rd[6*B+:B]),.io_w_req_bits_data_6(wd[6*B+:B]),
.io_r_resp_data_7(rd[7*B+:B]),.io_w_req_bits_data_7(wd[7*B+:B]),
.io_r_resp_data_8(rd[8*B+:B]),.io_w_req_bits_data_8(wd[8*B+:B]),
.io_r_resp_data_9(rd[9*B+:B]),.io_w_req_bits_data_9(wd[9*B+:B]),
.io_r_resp_data_10(rd[10*B+:B]),.io_w_req_bits_data_10(wd[10*B+:B]),
.io_r_resp_data_11(rd[11*B+:B]),.io_w_req_bits_data_11(wd[11*B+:B]),
.io_r_resp_data_12(rd[12*B+:B]),.io_w_req_bits_data_12(wd[12*B+:B]),
.io_r_resp_data_13(rd[13*B+:B]),.io_w_req_bits_data_13(wd[13*B+:B]),
.io_r_resp_data_14(rd[14*B+:B]),.io_w_req_bits_data_14(wd[14*B+:B]),
.io_r_resp_data_15(rd[15*B+:B]),.io_w_req_bits_data_15(wd[15*B+:B]));
always @(negedge clk) begin
  if(head<tail && when_due[head]==cyc) begin
    if(rd!==expected[head] || !rv) begin
      if(errs<2) $display("DIFF LLC_meta read=%0d exp=%h got=%h",head,expected[head][31:0],rd[31:0]);
      errs=errs+1;
    end
    head=head+1;
  end
end
initial begin
 done=0; wait(!rst); repeat(8300) @(negedge clk);
 for(i=0;i<400;i=i+1) begin
    while(!ready) @(negedge clk);
    #1; valid=1;
    idx=(i*3+i/8)%8;
    addr=idx*(585);
    wr=i<8 || (i>=32 && i%5==0);
    mask=(i<8 || N==1) ? 16'hffff : (i*31+7);
    if(wr) begin
      for(k=0;k<N;k=k+1) begin
        wd[k*B+:B]=(i*131+k*7+5) ^ (i>>2);
        if(mask[k]) model[idx][k*B+:B]=wd[k*B+:B];
      end
    end else begin
      expected[tail]=model[idx]; when_due[tail]=cyc+2; tail=tail+1;
    end
    @(negedge clk); #1; valid=0;
    repeat((i%13==0)?4:1) @(negedge clk);
 end
 repeat(10) @(negedge clk);
 if(head!=tail) $fatal(1,"test incomplete");
 $display("MATRIX LLC_meta reads=%0d errors=%0d",head,errs);
 done=1;
end
endmodule
module check585(input clk,rst,output reg done);
localparam W=448, B=28, N=16;
reg valid=0,wr=0;
reg [11:0] addr=0;
reg [W-1:0] wd;
reg [15:0] mask;
wire ready;
wire [W-1:0] rd;
reg [W-1:0] model[0:7];
reg [W-1:0] expected[0:511];
integer when_due[0:511];
integer head=0,tail=0,errs=0,j,k,idx,i;
integer cyc=0;
always @(posedge clk) cyc<=cyc+1;

wire rv;
SRAMTemplate_585 dut(.clock(clk),.reset(rst),.io_r_req_valid(valid && !wr),.io_w_req_valid(valid && wr),
.io_r_req_bits_setIdx(addr),.io_w_req_bits_setIdx(addr),.io_w_req_bits_waymask(mask),
.io_r_resp_valid(rv),.io_w_req_ready(ready),.io_pwctl_deact(1'b0),.io_pwctl_ret(1'b0),.io_pwctl_stop(1'b0),
.io_r_resp_data_0(rd[0*B+:B]),.io_w_req_bits_data_0(wd[0*B+:B]),
.io_r_resp_data_1(rd[1*B+:B]),.io_w_req_bits_data_1(wd[1*B+:B]),
.io_r_resp_data_2(rd[2*B+:B]),.io_w_req_bits_data_2(wd[2*B+:B]),
.io_r_resp_data_3(rd[3*B+:B]),.io_w_req_bits_data_3(wd[3*B+:B]),
.io_r_resp_data_4(rd[4*B+:B]),.io_w_req_bits_data_4(wd[4*B+:B]),
.io_r_resp_data_5(rd[5*B+:B]),.io_w_req_bits_data_5(wd[5*B+:B]),
.io_r_resp_data_6(rd[6*B+:B]),.io_w_req_bits_data_6(wd[6*B+:B]),
.io_r_resp_data_7(rd[7*B+:B]),.io_w_req_bits_data_7(wd[7*B+:B]),
.io_r_resp_data_8(rd[8*B+:B]),.io_w_req_bits_data_8(wd[8*B+:B]),
.io_r_resp_data_9(rd[9*B+:B]),.io_w_req_bits_data_9(wd[9*B+:B]),
.io_r_resp_data_10(rd[10*B+:B]),.io_w_req_bits_data_10(wd[10*B+:B]),
.io_r_resp_data_11(rd[11*B+:B]),.io_w_req_bits_data_11(wd[11*B+:B]),
.io_r_resp_data_12(rd[12*B+:B]),.io_w_req_bits_data_12(wd[12*B+:B]),
.io_r_resp_data_13(rd[13*B+:B]),.io_w_req_bits_data_13(wd[13*B+:B]),
.io_r_resp_data_14(rd[14*B+:B]),.io_w_req_bits_data_14(wd[14*B+:B]),
.io_r_resp_data_15(rd[15*B+:B]),.io_w_req_bits_data_15(wd[15*B+:B]));
always @(negedge clk) begin
  if(head<tail && when_due[head]==cyc) begin
    if(rd!==expected[head] || !rv) begin
      if(errs<2) $display("DIFF LLC_tag read=%0d exp=%h got=%h",head,expected[head][31:0],rd[31:0]);
      errs=errs+1;
    end
    head=head+1;
  end
end
initial begin
 done=0; wait(!rst); repeat(8300) @(negedge clk);
 for(i=0;i<400;i=i+1) begin
    while(!ready) @(negedge clk);
    #1; valid=1;
    idx=(i*3+i/8)%8;
    addr=idx*(585);
    wr=i<8 || (i>=32 && i%5==0);
    mask=(i<8 || N==1) ? 16'hffff : (i*31+7);
    if(wr) begin
      for(k=0;k<N;k=k+1) begin
        wd[k*B+:B]=(i*131+k*7+5) ^ (i>>2);
        if(mask[k]) model[idx][k*B+:B]=wd[k*B+:B];
      end
    end else begin
      expected[tail]=model[idx]; when_due[tail]=cyc+2; tail=tail+1;
    end
    @(negedge clk); #1; valid=0;
    repeat((i%13==0)?4:1) @(negedge clk);
 end
 repeat(10) @(negedge clk);
 if(head!=tail) $fatal(1,"test incomplete");
 $display("MATRIX LLC_tag reads=%0d errors=%0d",head,errs);
 done=1;
end
endmodule
module check590(input clk,rst,output reg done);
localparam W=32, B=2, N=16;
reg valid=0,wr=0;
reg [8:0] addr=0;
reg [W-1:0] wd;
reg [15:0] mask;
wire ready;
wire [W-1:0] rd;
reg [W-1:0] model[0:7];
reg [W-1:0] expected[0:511];
integer when_due[0:511];
integer head=0,tail=0,errs=0,j,k,idx,i;
integer cyc=0;
always @(posedge clk) cyc<=cyc+1;

wire rv;
SRAMTemplate_590 dut(.clock(clk),.reset(rst),.io_r_req_valid(valid && !wr),.io_w_req_valid(valid && wr),
.io_r_req_bits_setIdx(addr),.io_w_req_bits_setIdx(addr),.io_w_req_bits_waymask(mask),
.io_r_resp_valid(rv),.io_w_req_ready(ready),.io_pwctl_deact(1'b0),.io_pwctl_ret(1'b0),.io_pwctl_stop(1'b0),
.io_r_resp_data_0(rd[0*B+:B]),.io_w_req_bits_data_0(wd[0*B+:B]),
.io_r_resp_data_1(rd[1*B+:B]),.io_w_req_bits_data_1(wd[1*B+:B]),
.io_r_resp_data_2(rd[2*B+:B]),.io_w_req_bits_data_2(wd[2*B+:B]),
.io_r_resp_data_3(rd[3*B+:B]),.io_w_req_bits_data_3(wd[3*B+:B]),
.io_r_resp_data_4(rd[4*B+:B]),.io_w_req_bits_data_4(wd[4*B+:B]),
.io_r_resp_data_5(rd[5*B+:B]),.io_w_req_bits_data_5(wd[5*B+:B]),
.io_r_resp_data_6(rd[6*B+:B]),.io_w_req_bits_data_6(wd[6*B+:B]),
.io_r_resp_data_7(rd[7*B+:B]),.io_w_req_bits_data_7(wd[7*B+:B]),
.io_r_resp_data_8(rd[8*B+:B]),.io_w_req_bits_data_8(wd[8*B+:B]),
.io_r_resp_data_9(rd[9*B+:B]),.io_w_req_bits_data_9(wd[9*B+:B]),
.io_r_resp_data_10(rd[10*B+:B]),.io_w_req_bits_data_10(wd[10*B+:B]),
.io_r_resp_data_11(rd[11*B+:B]),.io_w_req_bits_data_11(wd[11*B+:B]),
.io_r_resp_data_12(rd[12*B+:B]),.io_w_req_bits_data_12(wd[12*B+:B]),
.io_r_resp_data_13(rd[13*B+:B]),.io_w_req_bits_data_13(wd[13*B+:B]),
.io_r_resp_data_14(rd[14*B+:B]),.io_w_req_bits_data_14(wd[14*B+:B]),
.io_r_resp_data_15(rd[15*B+:B]),.io_w_req_bits_data_15(wd[15*B+:B]));
always @(negedge clk) begin
  if(head<tail && when_due[head]==cyc) begin
    if(rd!==expected[head] || !rv) begin
      if(errs<2) $display("DIFF SF_meta read=%0d exp=%h got=%h",head,expected[head][31:0],rd[31:0]);
      errs=errs+1;
    end
    head=head+1;
  end
end
initial begin
 done=0; wait(!rst); repeat(8300) @(negedge clk);
 for(i=0;i<400;i=i+1) begin
    while(!ready) @(negedge clk);
    #1; valid=1;
    idx=(i*3+i/8)%8;
    addr=idx*(73);
    wr=i<8 || (i>=32 && i%5==0);
    mask=(i<8 || N==1) ? 16'hffff : (i*31+7);
    if(wr) begin
      for(k=0;k<N;k=k+1) begin
        wd[k*B+:B]=(i*131+k*7+5) ^ (i>>2);
        if(mask[k]) model[idx][k*B+:B]=wd[k*B+:B];
      end
    end else begin
      expected[tail]=model[idx]; when_due[tail]=cyc+2; tail=tail+1;
    end
    @(negedge clk); #1; valid=0;
    repeat((i%13==0)?4:1) @(negedge clk);
 end
 repeat(10) @(negedge clk);
 if(head!=tail) $fatal(1,"test incomplete");
 $display("MATRIX SF_meta reads=%0d errors=%0d",head,errs);
 done=1;
end
endmodule
module check591(input clk,rst,output reg done);
localparam W=496, B=31, N=16;
reg valid=0,wr=0;
reg [8:0] addr=0;
reg [W-1:0] wd;
reg [15:0] mask;
wire ready;
wire [W-1:0] rd;
reg [W-1:0] model[0:7];
reg [W-1:0] expected[0:511];
integer when_due[0:511];
integer head=0,tail=0,errs=0,j,k,idx,i;
integer cyc=0;
always @(posedge clk) cyc<=cyc+1;

wire rv;
SRAMTemplate_591 dut(.clock(clk),.reset(rst),.io_r_req_valid(valid && !wr),.io_w_req_valid(valid && wr),
.io_r_req_bits_setIdx(addr),.io_w_req_bits_setIdx(addr),.io_w_req_bits_waymask(mask),
.io_r_resp_valid(rv),.io_w_req_ready(ready),.io_pwctl_deact(1'b0),.io_pwctl_ret(1'b0),.io_pwctl_stop(1'b0),
.io_r_resp_data_0(rd[0*B+:B]),.io_w_req_bits_data_0(wd[0*B+:B]),
.io_r_resp_data_1(rd[1*B+:B]),.io_w_req_bits_data_1(wd[1*B+:B]),
.io_r_resp_data_2(rd[2*B+:B]),.io_w_req_bits_data_2(wd[2*B+:B]),
.io_r_resp_data_3(rd[3*B+:B]),.io_w_req_bits_data_3(wd[3*B+:B]),
.io_r_resp_data_4(rd[4*B+:B]),.io_w_req_bits_data_4(wd[4*B+:B]),
.io_r_resp_data_5(rd[5*B+:B]),.io_w_req_bits_data_5(wd[5*B+:B]),
.io_r_resp_data_6(rd[6*B+:B]),.io_w_req_bits_data_6(wd[6*B+:B]),
.io_r_resp_data_7(rd[7*B+:B]),.io_w_req_bits_data_7(wd[7*B+:B]),
.io_r_resp_data_8(rd[8*B+:B]),.io_w_req_bits_data_8(wd[8*B+:B]),
.io_r_resp_data_9(rd[9*B+:B]),.io_w_req_bits_data_9(wd[9*B+:B]),
.io_r_resp_data_10(rd[10*B+:B]),.io_w_req_bits_data_10(wd[10*B+:B]),
.io_r_resp_data_11(rd[11*B+:B]),.io_w_req_bits_data_11(wd[11*B+:B]),
.io_r_resp_data_12(rd[12*B+:B]),.io_w_req_bits_data_12(wd[12*B+:B]),
.io_r_resp_data_13(rd[13*B+:B]),.io_w_req_bits_data_13(wd[13*B+:B]),
.io_r_resp_data_14(rd[14*B+:B]),.io_w_req_bits_data_14(wd[14*B+:B]),
.io_r_resp_data_15(rd[15*B+:B]),.io_w_req_bits_data_15(wd[15*B+:B]));
always @(negedge clk) begin
  if(head<tail && when_due[head]==cyc) begin
    if(rd!==expected[head] || !rv) begin
      if(errs<2) $display("DIFF SF_tag read=%0d exp=%h got=%h",head,expected[head][31:0],rd[31:0]);
      errs=errs+1;
    end
    head=head+1;
  end
end
initial begin
 done=0; wait(!rst); repeat(8300) @(negedge clk);
 for(i=0;i<400;i=i+1) begin
    while(!ready) @(negedge clk);
    #1; valid=1;
    idx=(i*3+i/8)%8;
    addr=idx*(73);
    wr=i<8 || (i>=32 && i%5==0);
    mask=(i<8 || N==1) ? 16'hffff : (i*31+7);
    if(wr) begin
      for(k=0;k<N;k=k+1) begin
        wd[k*B+:B]=(i*131+k*7+5) ^ (i>>2);
        if(mask[k]) model[idx][k*B+:B]=wd[k*B+:B];
      end
    end else begin
      expected[tail]=model[idx]; when_due[tail]=cyc+2; tail=tail+1;
    end
    @(negedge clk); #1; valid=0;
    repeat((i%13==0)?4:1) @(negedge clk);
 end
 repeat(10) @(negedge clk);
 if(head!=tail) $fatal(1,"test incomplete");
 $display("MATRIX SF_tag reads=%0d errors=%0d",head,errs);
 done=1;
end
endmodule
module check596(input clk,rst,output reg done);
localparam W=256, B=256, N=1;
reg valid=0,wr=0;
reg [14:0] addr=0;
reg [W-1:0] wd;
reg [15:0] mask;
wire ready;
wire [W-1:0] rd;
reg [W-1:0] model[0:7];
reg [W-1:0] expected[0:511];
integer when_due[0:511];
integer head=0,tail=0,errs=0,j,k,idx,i;
integer cyc=0;
always @(posedge clk) cyc<=cyc+1;

HomeDatRam dut(clk,rst,ready,valid,addr,wr,wd,rd);
always @(negedge clk) begin
  if(head<tail && when_due[head]==cyc) begin
    if(rd!==expected[head]) begin
      if(errs<2) $display("DIFF LLC_data read=%0d exp=%h got=%h",head,expected[head][31:0],rd[31:0]);
      errs=errs+1;
    end
    head=head+1;
  end
end
initial begin
 done=0; wait(!rst); repeat(8300) @(negedge clk);
 for(i=0;i<400;i=i+1) begin
    while(!ready) @(negedge clk);
    #1; valid=1;
    idx=(i*3+i/8)%8;
    addr=idx*(4681);
    wr=i<8 || (i>=32 && i%5==0);
    mask=(i<8 || N==1) ? 16'hffff : (i*31+7);
    if(wr) begin
      for(k=0;k<N;k=k+1) begin
        wd[k*B+:B]=(i*131+k*7+5) ^ (i>>2);
        if(mask[k]) model[idx][k*B+:B]=wd[k*B+:B];
      end
    end else begin
      expected[tail]=model[idx]; when_due[tail]=cyc+5; tail=tail+1;
    end
    @(negedge clk); #1; valid=0;
    repeat((i%13==0)?4:1) @(negedge clk);
 end
 repeat(10) @(negedge clk);
 if(head!=tail) $fatal(1,"test incomplete");
 $display("MATRIX LLC_data reads=%0d errors=%0d",head,errs);
 done=1;
end
endmodule
