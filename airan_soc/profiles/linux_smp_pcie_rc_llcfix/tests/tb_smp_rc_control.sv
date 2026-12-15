`timescale 1ns/1ps
module tb_smp_control;
 reg clk=0;always #10 clk=~clk;
 reg rstn=0,hold=1,ddr=0,ready=0,irq=0;
 reg [2:0] pcie_irq=0;
 reg [31:0] vector=32'h10000000;
 wire cr,dr,rearm,reset;wire [1:0] hreset;wire [95:0] vectors;wire [63:0] intrs;
 airan_smp_rc_control dut(pcie_irq,clk,rstn,hold,ddr,ready,vector,irq,cr,dr,rearm,reset,hreset,vectors,intrs);
 task cycles(input integer n);repeat(n)@(posedge clk);#1;endtask
 task check(input bit good,input string msg);if(!good)$fatal(1,"%s",msg);endtask
 initial begin
  cycles(3);rstn=1;cycles(80);check(hreset===2'b11,"both harts held before DDR ready");
  ddr=1;ready=1;cycles(80);check(hreset===2'b11,"host hold must block both harts");
  hold=0;cycles(80);check(hreset===2'b00,"both harts release together");
  check(vectors=={48'h10000000,48'h10000000},"both boot vectors");
  irq=1;#1;check(intrs===64'h8,"UART is PLIC source4 exactly once");irq=0;
  pcie_irq=3'b001; #1; check(intrs===64'h0000000100000000,"PCIe misc is PLIC source33");
  pcie_irq=3'b010; #1; check(intrs===64'h0000000200000000,"PCIe MSI0 is PLIC source34");
  pcie_irq=3'b100; #1; check(intrs===64'h0000000400000000,"PCIe MSI1 is PLIC source35");
  irq=1; pcie_irq=3'b111; #1; check(intrs===64'h0000000700000008,"UART and PCIe preserve separate sources");
  irq=0; pcie_irq=0;
  vector=32'h10001000;cycles(5);check(vectors=={48'h10000000,48'h10000000},"running vectors must remain stable");
  hold=1;cycles(80);check(hreset===2'b11,"cluster reset on hold");
  hold=0;cycles(80);check(hreset===2'b00,"cluster re-release");
  check(vectors=={48'h10001000,48'h10001000},"new vector sampled while held");
  ready=0;#1;check(hreset===2'b11,"data fault must assert both resets");cycles(20);ready=1;cycles(80);
  check(hreset===2'b11 && rearm,"fault cannot auto-restart cluster");
  hold=1;cycles(80);hold=0;cycles(80);check(hreset===2'b00,"explicit rearm releases both");
  @(negedge clk);#2;rstn=0;#1;check(hreset===2'b11,"short external reset asserts both");rstn=1;
  cycles(10);check(hreset===2'b11,"short reset must be stretched");
  cycles(80);check(hreset===2'b11,"external reset requires host rearm");
  hold=1;cycles(80);hold=0;cycles(80);check(hreset===2'b00,"restart after external reset");
  $display("SMP_RC_CLUSTER_RESET_VECTOR_PLIC_SIM_PASS");$finish;
 end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
