from pathlib import Path
import re,json,hashlib
P=Path(__file__).resolve().parents[1];S=P.parents[1]
src=S/'profiles/linux_vendor_ddr/rtl/airan_uvhs2_top.v';s=src.read_text();abi=json.loads((P/'build/wrapper_abi.json').read_text())
# Reuse existing peripheral BD only when the complete CPU AXI boundary matches.
for kind,prefix in [('memory','cpu_mem_'),('peripheral','cpu_io_')]:
 for raw,v in abi['ports'].items():
  if not raw.startswith(kind+'_'):continue
  signal=prefix+raw[len(kind)+1:];m=re.search(r'\bwire\s*(?:\[(\d+):0\]\s*)?'+re.escape(signal)+r'\s*;',s)
  assert m,'Missing existing bus signal '+signal
  width=int(m[1])+1 if m[1] else 1
  assert width==v['width'],f'Peripheral BD must be regenerated: {signal} {width}!={v["width"]}'
s=s[s.index('`default_nettype none'):]
s=s.replace('module airan_uvhs2_top (','module airan_uvhs2_smp_top (',1)
s=s.replace('    // HOST CONTROL / AE_CONFIRM:', '    output wire [1:0] o_hart_halted,\n    output wire [1:0] o_hart_critical_error,\n\n    // HOST CONTROL / AE_CONFIRM:',1)
start=s.index('    // [KNOWN] Separate control and data reset islands.')
end=s.index('    // [KNOWN] Real XiangShan CPU instance.',start)
s=s[:start]+'''    wire [1:0] hart_reset;
    wire [95:0] hart_reset_vectors;
    airan_smp_control u_cluster_control (
      .clk(i_clk), .rstn(i_rstn), .cpu_hold(cpu_hold),
      .ddr_calib_done(i_ddr_calib_done), .data_ready(i_data_ready),
      .boot_address(boot_address), .uart_irq(uart_irq),
      .ctrl_aresetn(ctrl_aresetn), .data_aresetn(data_aresetn),
      .rearm_required(rearm_required), .cpu_reset(cpu_reset),
      .hart_reset(hart_reset), .hart_reset_vector(hart_reset_vectors), .ext_intrs(ext_intrs)
    );
    assign o_ctrl_aresetn = ctrl_aresetn;
    assign o_data_aresetn = data_aresetn;
    assign o_cpu_rearm_required = rearm_required;
    assign o_cpu_reset = cpu_reset;
    assign o_cpu_halted = &o_hart_halted;
    assign o_cpu_critical_error = |o_hart_critical_error;

'''+s[end:]
s=s.replace('xstop_wrapper u_cpu (','xstop_wrapper_smp u_cpu (',1)
s=re.sub(r'\.riscv_halt\s*\(o_cpu_halted\)', '.riscv_halt(o_hart_halted)',s)
s=re.sub(r'\.riscv_critical_error\s*\(o_cpu_critical_error\)', '.riscv_critical_error(o_hart_critical_error)',s)
s=re.sub(r'\.rst_vec\s*\(reset_vector\)', '.rst_vec(hart_reset_vectors)',s)
s=s.replace('        .ext_intrs                            (ext_intrs)','        .nmi(4\'b0),\n        .debug_reset(),\n        .ext_intrs                            (ext_intrs)',1)
for unused in ['reset_vector','data_arstn','cpu_block']:
 s=re.sub(r'^\s*wire\s*(?:\[[^]]+\]\s*)?'+unused+r'\s*;\n','\n',s,flags=re.M)
header='''// Offline two-hart integration candidate. NOT the active F0 top.
// CPU RTL and AXI ABI come from the isolated MinimalMatrixConfig 2-core run.
// One common reset island and stable boot vector for both coherent harts.
// UART source4 feeds the shared internal PLIC; CLINT/PLIC contexts live in XSTop.
// Halt summary means ALL harts halted; critical-error summary means ANY hart.
// External DDR/host interfaces remain unchanged. No FPGA signoff or board test.
'''
(P/'rtl/airan_uvhs2_smp_top.v').write_text(header+s)
(P/'build/system_boundary.json').write_text(json.dumps({'source':str(src),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'cpu_axi_boundary_compatible':True,'peripheral_bd_reused_without_truncation':True,'cluster_reset':'common, no per-hart hard reset','halt_summary':'all','critical_error_summary':'any','uart_source':4,'board_verified':False},indent=2)+'\n')
print('DUAL_CORE_SYSTEM_TOP_RENDERED_AXI_BOUNDARY_MATCH')
