from pathlib import Path
import re,json,hashlib,zipfile
p=Path(__file__).resolve().parents[1];r=p.parents[1]
def ports(f):
 s=f.read_text().split('`pragma protect',1)[0];s=re.sub(r'/\*.*?\*/|\(\*.*?\*\)','',s,flags=re.S)
 return {n:(d,int(hi)-int(lo)+1 if hi else 1) for d,hi,lo,n in re.findall(r'\b(input|output|inout)\s*(?:wire\s+)?(?:\[(\d+):(\d+)\])?\s*(\w+)\s*;',s)}
ref=r/'profiles/ddr_vendor_reference';proof=json.loads((ref/'build/bringup/onboard_result.json').read_text());assert proof['ddr_rw_pass'] and proof['reset_recalibration_pass']
base_xci=next((ref/'build/vendor_ip').rglob('design_1_ddr4_pl_0_0.xci'));new_xci=next((p/'build/vendor_ip').rglob('design_1_ddr4_pl_0_0.xci'))
def config(f):return {k:v[0]['value'] for k,v in json.loads(f.read_text())['ip_inst']['parameters']['component_parameters'].items() if k!='Component_Name'}
a,b=config(base_xci),config(new_xci);assert a==b,[(k,a.get(k),b.get(k)) for k in a.keys()|b.keys() if a.get(k)!=b.get(k)]
items=[]
for name,base,expected in [
 ('airan_host_adapter_bd',r/'build/platform_dcps/airan_host_adapter_bd',json.loads((r/'config/host_adapter_bd_ports.json').read_text())),
 ('airan_peripherals_bd',r/'build/platform_dcps/airan_peripherals_bd',json.loads((r/'profiles/linux_minimal/config/peripherals_bd_ports.json').read_text())['ports']),
 ('uvw_general_bus',r/'build/general_bus_axi4_60/uvw_general_bus',json.loads((r/'config/general_bus_axi4_ports.json').read_text())),
 ('airan_ddr_backend',p/'build/ip',ports(r/'build/platform_dcps/airan_ddr_backend/airan_ddr_backend_Stub.v'))]:
 expected={k:tuple(v) for k,v in expected.items()};stub=base/(name+'_Stub.v');dcp=base/(name+'.dcp');actual=ports(stub);assert actual==expected,(name,'ABI mismatch',set(expected)-set(actual),set(actual)-set(expected),[(k,expected[k],actual[k]) for k in expected.keys()&actual.keys() if expected[k]!=actual[k]])
 with zipfile.ZipFile(dcp) as z:xdc=[v for v in z.namelist() if v.endswith('.xdc')]
 assert xdc,(name,'No native constraints')
 items.append({'module':name,'ports':len(actual),'dcp':str(dcp),'sha256':hashlib.sha256(dcp.read_bytes()).hexdigest(),'native_xdc_files':len(xdc)})
print(json.dumps({'status':'ABI_AND_NATIVE_DDR_CONFIG_PASS','native_ddr_parameters_equal_passed_reference':True,'native_ddr_parameter_count':len(a),'ecc_control_register_access':'DECERR in this minimum profile; unused by board top','ips':items},indent=2))
