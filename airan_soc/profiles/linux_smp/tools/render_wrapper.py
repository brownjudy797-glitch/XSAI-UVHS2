"""Render a two-hart wrapper from actual generated XSTop port declarations."""
import re,json,hashlib
from pathlib import Path
P=Path(__file__).resolve().parents[1]
def parse_ports(path):
 s=path.read_text();m=re.search(r'\bmodule\s+XSTop\s*\((.*?)\);',s,re.S)
 if not m:raise ValueError('Missing ANSI XSTop declaration')
 h=re.sub(r'/\*.*?\*/|//[^\n]*','',m[1],flags=re.S);ports={};direction=None;width=1
 for item in h.split(','):
  item=item.strip()
  if not item:continue
  m=re.fullmatch(r'(?:(input|output|inout)\s+)?(?:(?:wire|reg|logic)\s+)?(?:\[(\d+):(\d+)\]\s*)?(\w+)',item)
  if not m:raise ValueError('Unsupported port syntax: '+item[:100])
  if m[1]:direction=m[1];width=int(m[2])-int(m[3])+1 if m[2] else 1
  elif m[2]:width=int(m[2])-int(m[3])+1
  if not direction:raise ValueError('Port has no direction')
  ports[m[4]]={'direction':direction,'width':width}
 return ports

def render(top):
 ports=parse_ports(top);decls={};connections={}
 def port(name,d,w=1):
  if name in decls:assert decls[name]==(d,w)
  decls[name]=(d,w)
 def link(raw,name,d=None,w=None):
  v=ports[raw];port(name,d or v['direction'],w or v['width']);connections[raw]=name
 for raw,v in ports.items():
  if raw.startswith(('memory_','peripheral_')):link(raw,raw)
 for raw,name in {'io_clock':'clk','io_reset':'rst','io_rtc_clock':'rtc_clk','io_extIntrs':'ext_intrs','io_debug_reset':'debug_reset'}.items():link(raw,name)
 for raw in ports:
  if raw.startswith('io_systemjtag_'):
   name=raw.replace('io_systemjtag_jtag_','jtag_').replace('io_systemjtag_','jtag_').lower();link(raw,name)
 port('rst_vec','input',96);port('nmi','input',4);port('riscv_halt','output',2);port('riscv_critical_error','output',2)
 for h in range(2):
  assert ports['io_riscv_rst_vec_'+str(h)]['width']==48
  connections['io_riscv_rst_vec_'+str(h)]=f'rst_vec[{48*h} +: 48]'
  for i in range(2):connections[f'nmi_{h}_{i}']=f'nmi[{2*h+i}]'
  for kind in ['halt','critical_error']:connections[f'io_riscv_{kind}_{h}']=f'riscv_{kind}[{h}]'
  prefix=f'io_traceCoreInterface_{h}_'
  for raw,v in ports.items():
   if not raw.startswith(prefix):continue
   if '_fromEncoder_' in raw:
    assert v['direction']=='input';connections[raw]="1'b0"
   else:
    field=raw.split('_toEncoder_',1)[1];name='trace_'+field;w=v['width'];port(name,'output',2*w);connections[raw]=f'{name}[{h*w} +: {w}]'
 for raw,v in ports.items():
  if raw in connections:continue
  if raw=='io_sram_config' or raw=='io_pll0_lock' or raw.startswith('io_cacheable_check_req_'):
   assert v['direction']=='input';connections[raw]=f"{v['width']}'b0"
  elif raw.startswith(('io_pll0_ctrl_','io_cacheable_check_resp_')):
   assert v['direction']=='output';connections[raw]=''
  else:raise ValueError('Unreviewed XSTop port '+raw)
 lines=['`default_nettype none','// Generated from actual two-hart XSTop ABI; does not synthesize a CPU stub.','module xstop_wrapper_smp (']
 for i,(name,(d,w)) in enumerate(decls.items()):lines.append(f' {d} wire '+(f'[{w-1}:0] ' if w>1 else '')+name+(',' if i<len(decls)-1 else ''))
 lines+=[');',' XSTop xstop (']
 for i,(raw,target) in enumerate(connections.items()):lines.append(f'  .{raw}({target})'+(',' if i<len(connections)-1 else ''))
 lines+=[' );','endmodule','`default_nettype wire','']
 (P/'rtl/xstop_wrapper_smp.v').write_text('\n'.join(lines));proof={'top_file':str(top),'top_sha256':hashlib.sha256(top.read_bytes()).hexdigest(),'ports':ports,'wrapper_ports':decls,'connections':connections,'num_harts':2,'scope':'Port mapping only; no CPU simulation or FPGA signoff'};(P/'build/wrapper_abi.json').write_text(json.dumps(proof,indent=2)+'\n');return proof
if __name__=='__main__':
 import sys
 render(Path(sys.argv[1]));print('DUAL_CORE_WRAPPER_RENDERED_FROM_ACTUAL_ABI')
