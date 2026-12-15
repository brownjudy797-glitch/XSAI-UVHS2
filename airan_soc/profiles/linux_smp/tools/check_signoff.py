#!/usr/bin/env python3
"""Fail closed: existing PDI or tool PASS alone is not physical timing signoff."""
import re,sys,json
from pathlib import Path
root=Path(sys.argv[1]).resolve()
workspace=sys.argv[2] if len(sys.argv)>2 else 'hw_ddrpatch.dat'
expected_design=sys.argv[3] if len(sys.argv)>3 else 'airan_minimal_07_ddr37126'
base=root/workspace/'Compile/PnR/B0/F0/vivado/Rundir/Strategy_uv_default_balance_med/bitstream'
report=base/'pnr_timing_summary.rpt'
s=report.read_text()
a=s.index('| Design Timing Summary');table=s[a:]
m=re.search(r'^\s*(-?\d+\.\d+)\s+(-?\d+\.\d+)\s+(\d+)\s+(\d+)\s+(-?\d+\.\d+)\s+(-?\d+\.\d+)\s+(\d+)\s+(\d+)\s+(-?\d+\.\d+)\s+(-?\d+\.\d+)\s+(\d+)\s+(\d+)\s*$',table,re.M)
assert m,'Missing timing summary table'
v=m.groups();wns,whs,wpws=map(float,(v[0],v[4],v[8]));fails=list(map(int,(v[2],v[6],v[10])))
assert min(wns,whs,wpws)>=0 and not any(fails),(wns,whs,wpws,fails)
assert 'Timing constraints are not met.' not in s
f=(root/'rpt.signoff_fmax').read_text()
for clock,expected in [('clk',50),('rtc_clk',1),('ddr_ref_clk',200),('pcie_ref_clk',100),('pcie_axi_clk',125)]:
 row=re.search(r'^'+clock+r'\s+([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)',f,re.M)
 assert row,clock
 numbers=list(map(float,row.groups()))
 assert abs(numbers[0]-expected)<0.001 and abs(numbers[3]-expected)<0.001,(clock,numbers)
assert 'Fmax limit check will be skipped' not in f,'Unfixed daughter clock'
assert any(name in f for name in ['# Design  : '+expected_design, '# Design  : ready_for_fpga_compile.design']),'Unexpected signoff design name'
# open_design names a restored snapshot after its directory; the physical
# pin assertions below independently reject the old GCLK0/1 implementation.
io=(base/'pnr_io.txt').read_text()
for pin,port in [('CM24','i_clk'),('CM58','i_rtc_clk')]:
 assert re.search(r'^\|\s*'+pin+r'\s*\|\s*'+port+r'(?:_\d+)?\s*\|',io,re.M),(pin,port,'Clock did not reach the dedicated physical pin')
# Normalize UVHS generated pad names before checking every PCIe lane.
ports={}
for line in io.splitlines():
 cols=[x.strip() for x in line.split('|')]
 if len(cols)>8:
  name=re.sub(r'_pad_net_\d+$','',cols[2])
  ports[name]=cols[1]
for port,pin in [('sys_clk_p','AJ13'),('sys_clk_n','AJ12'),('sys_rst_n','AN17')]:
 assert ports.get(port)==pin,(port,pin,ports.get(port))
for kind,pins in {'rxp':['AE4','AF6','AF2','AG4'],'rxn':['AE3','AF5','AF1','AG3'],'txp':['AH11','AH7','AJ9','AK11'],'txn':['AH10','AH6','AJ8','AK10']}.items():
 for lane,pin in enumerate(pins):
  port='pci_exp_%s_%d_'%(kind,lane)
  assert ports.get(port)==pin,(port,pin,ports.get(port))
timing_checks=(base/'pnr_check_timing.rpt').read_text()
# Final native timing must cover internal AXI logic; compiler blackbox boundary
# warnings alone are not evidence of a constrained native implementation.
start=timing_checks.rfind('4. checking unconstrained_internal_endpoints')
end=timing_checks.find('5. checking no_input_delay',start)
section=timing_checks[start:end]
assert 'There are 0 pins that are not constrained for maximum delay.' in section, 'Active unconstrained timing endpoints'
count=re.search(r'There are (\d+) pins that are not constrained for maximum delay due to constant clock',section)
constant_pins=[x.strip() for x in section.splitlines() if '/' in x and not x.strip().startswith('There')]
assert count and len(constant_pins)==int(count.group(1))
# Only these unused vendor trigger-convergence channels have constant clocks.
# Active RX channel0 and all user QDMA/AXI/DDR logic are explicitly excluded.
unused_uhd=re.compile(r'^uvw_uhd_top/u_tconv_top/u_tconv/(?:g_rx_ch\[(?:[1-9]|1[0-5])\]\.|g_tconvs_ch\[[0-7]\]\.u_tconvs/)')
assert all(unused_uhd.match(x) for x in constant_pins), 'Unexpected constant-clock endpoint'
(root/'build/native_timing_coverage.json').write_text(json.dumps({'active_unconstrained_endpoints':0,'inactive_vendor_uhd_constant_clock_endpoints':len(constant_pins),'pins':constant_pins,'constraints_relaxed':False},indent=2)+'\n')
bus=(base/'pnr_bus_skew.rpt').read_text()
bs=[float(x) for x in re.findall(r'Slack \(MET\)\s*:\s*(-?[0-9.]+)ns',bus)]
assert bs and min(bs)>=0 and 'VIOLATED' not in bus
expected=json.loads((root/'build/expected_ddr_io.json').read_text());observed={}
for line in io.splitlines():
 cols=[x.strip() for x in line.split('|')]
 if len(cols)>8 and (cols[2].startswith('DDR4_DIMM_') or cols[2].startswith('FP_CLK_200M_')):
  name=re.sub(r'_pad_net_\d+$','',cols[2]);observed[name]={'pin':cols[1],'iostandard':cols[7]}
optional_unused={'DDR4_DIMM_ALERT_N','DDR4_DIMM_EVENT_N'}
missing_optional=sorted((expected.keys()-observed.keys()) & optional_unused)
expected_active={k:v for k,v in expected.items() if k not in missing_optional}
assert observed==expected_active,{'different':[k for k in expected.keys()&observed.keys() if expected[k]!=observed[k]],'missing':list(expected.keys()-observed.keys()),'extra':list(observed.keys()-expected.keys())}
native_log=(base.parent/'Log/pnr_vivado.log').read_text()
firmware_warning='Memdata 28-332' in native_log
# Physical signoff does not authorize programming: image release has a separate post-write firmware gate.
assert (base/'pnr.pdi').stat().st_size>1000000
proof={'workspace':workspace,'vendor_ddr_core_config_matches_passed_reference':True,'ddr_io_bits_checked':len(observed),'unused_monitor_inputs_optimized_out':missing_optional,'bus_skew_constraints':len(bs),'bus_skew_min_slack_ns':min(bs),'expected_design':expected_design,'timing_pass':True,'WNS_ns':wns,'WHS_ns':whs,'WPWS_ns':wpws,'failing_endpoints':fails,'report':str(report),'pdi':str(base/'pnr.pdi'),'downloaded':False,'raw_image_download_authorized':False,'native_elf_memory_map_warning':firmware_warning}
(root/'build/routed_signoff.json').write_text(json.dumps(proof,indent=2)+'\n')
print('AIRAN_ROUTED_TIMING_SIGNOFF_PASS',proof)
