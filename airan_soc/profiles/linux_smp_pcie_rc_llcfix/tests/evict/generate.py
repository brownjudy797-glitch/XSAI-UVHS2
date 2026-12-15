from pathlib import Path
root=Path(__file__).resolve().parents[2]
sim=root.parent/'linux_smp/sim/linux'
src=root/'tests/evict'
d=root/'build/evict'
boot=(src/'cpu-ddr-bulk.S').read_text()
# No BDF writes in the simulated SoC. Both per-hart PMA and shared checks remain.
start=boot.split('enter_sbi:')[0].replace(' airan_init_rc_bdf',' nop')
end=boot[boot.index('bad_bulk:'):]
# 64 lines per hart, 1 MiB stride. Distinct harts own adjacent cache lines.
body="""
enter_sbi:
 li s1, 12
 li s4, 0x9d000000
 slli s3,s2,6
 or s4,s4,s3
 li a3,0x513e76ba280d44c7
 li a6,64
 li a7,0
again:
 sw s1,52(s0)
 fence iorw,iorw
 li a0,0
outer:
 slli t0,a0,20
 xor t0,t0,s4
 li t1,8
inner:
 xor a4,t0,a3
 bnez a7,read
 sd a4,0(t0)
 j next
read:
 ld a5,0(t0)
 bne a4,a5,bad_bulk
next:
 addi t0,t0,8
 addi t1,t1,-1
 bnez t1,inner
 addi a0,a0,1
 bltu a0,a6,outer
 fence iorw,iorw
 bnez a7,complete
 li a7,1
 li s1,13
 j again
complete:
 li t0,0x75
 sw t0,52(s0)
 fence iorw,iorw
99: wfi
 j 99b
"""
(d/'stress.S').write_text(start+body+end)
(d/'link.ld').write_text('OUTPUT_ARCH(riscv)\nENTRY(_start)\nSECTIONS { . = 0x10000000; .text : { *(.text.init) *(.text*) } }\n')
tb=(sim/'tb_smp_real.sv').read_text()
checks="""
integer writes=0, reads=0;
always @(posedge clk) if (!rst) begin
 if(memory_bready && memory_bvalid && memory_bresp!=0) $fatal(1,"AXI B error");
 if(memory_rready && memory_rvalid && memory_rresp!=0) $fatal(1,"AXI R error");
 if(memory_wvalid && memory_wready) begin
   writes<=writes+1;
   for(integer k=0;k<4;k=k+1) begin
     if(memory_wstrb[k*8+:8] != 0 && memory_wdata[k*64+:64] !==
        (64'h513e76ba280d44c7 ^ (({16'b0,memory_model.waddr} & ~64'h1f)+8*k)))
          $fatal(1,"AXI write mismatch addr=%h lane=%d got=%h",memory_model.waddr,k,memory_wdata[k*64+:64]);
   end
 end
 if(memory_rvalid && memory_rready) reads<=reads+1;
end
wire [63:0] h0=peripheral_model.mem['h7e00/8],h1=peripheral_model.mem['h7e40/8];
wire [31:0] s0=peripheral_model.mem['h7e30/8][63:32],s1=peripheral_model.mem['h7e70/8][63:32];
always @(negedge clk) begin
 if(tick%10000==0) begin $display("EVICT tick=%0d h0=%h h1=%h stages=%h/%h reads=%0d writes=%0d",tick,h0,h1,s0,s1,reads,writes); $fflush(); end
 if(h0[31:0]=='h504d4146 || h1[31:0]=='h504d4146)
    $fatal(1,"boot/compare failed h0=%h h1=%h address0=%h address1=%h",h0,h1,peripheral_model.mem['h7d00/8],peripheral_model.mem['h7d40/8]);
 if(s0=='h75 && s1=='h75 && h0[31:0]=='h504d4131 && h1[31:0]=='h504d4131) begin
   $display("DUAL_CPU_COMPARE_PASS cycles=%0d words=1024 reads=%0d writes=%0d",tick,reads,writes);
   if(writes==0) $fatal(1,"No AXI writeback observed");
   $display("DUAL_EVICTION_AXI_WRITEBACK_PASS"); $finish;
 end
 if(tick>=250000) $fatal(1,"cycle limit");
end
"""
(d/'tb_smp_real.sv').write_text(tb.rsplit('endmodule',1)[0]+checks+'endmodule\n')
f=(root/'filelists/soc.f').read_text().splitlines()
f=f[:f.index(str(root.parent/'linux_smp/rtl/xstop_wrapper_smp.v'))+1]
assert len(f)>2000 and len([s for s in f if '/rtl/llc/' in s])==5
(d/'rtl.f').write_text('\n'.join(f+[str(sim/'axi_linux_memory.sv'),str(d/'tb_smp_real.sv')])+'\n')
