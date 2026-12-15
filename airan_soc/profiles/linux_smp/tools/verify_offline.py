from pathlib import Path
import json,hashlib,subprocess,sys
from dtb import read_dtb,cells,strings
P=Path(__file__).resolve().parents[1]
def h(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def verify():
 g=json.loads((P/'build/generation_result.json').read_text());assert g['cpu_rtl_generated'] and g['num_harts']==2 and not g['fpga_compiled'] and not g['board_accessed']
 a=json.loads((P/'build/wrapper_abi.json').read_text());assert a['num_harts']==2 and h(Path(a['top_file']))==a['top_sha256']
 for i in range(2):
  assert a['connections'][f'io_riscv_rst_vec_{i}']==f'rst_vec[{48*i} +: 48]'
  for j in range(2):assert a['connections'][f'nmi_{i}_{j}']==f'nmi[{2*i+j}]'
 t=json.loads((P/'build/interrupt_topology.json').read_text());assert t['hart_ids']==[0,1] and t['generated_plic_ndev']==66
 nodes=read_dtb(P/'build/airan-smp.dtb');cpus=sorted(k for k,v in nodes.items() if v.get('device_type')==b'cpu\0');assert len(cpus)==2
 ph=[]
 for i,k in enumerate(cpus):
  n=nodes[k];assert cells(n['reg'])==[i] and cells(n['clock-frequency'])==[50000000];assert n['mmu-type']==b'riscv,sv48\0';ph.append(cells(nodes[k+'/interrupt-controller']['phandle'])[0])
 assert cells(nodes['/cpus']['timebase-frequency'])==[1000000]
 assert cells(nodes['/soc/clint@38000000']['interrupts-extended'])==[ph[0],3,ph[0],7,ph[1],3,ph[1],7]
 plic=nodes['/soc/interrupt-controller@3c000000'];assert cells(plic['interrupts-extended'])==[ph[0],11,ph[0],9,ph[1],11,ph[1],9];assert cells(plic['riscv,ndev'])==[66]
 assert cells(nodes['/soc/serial@40600000']['interrupts'])==[4]
 assert cells(nodes['/memory@80000000']['reg'])==[0,0x80000000,0,0x40000000]
 cfg=(P/'build/linux/.config').read_text().splitlines()
 for line in ['CONFIG_SMP=y','CONFIG_NR_CPUS=2','CONFIG_HOTPLUG_CPU=y','CONFIG_RISCV_SBI=y','CONFIG_USBIP_CORE=y','CONFIG_USBIP_VHCI_HCD=y','CONFIG_TUN=y']:assert line in cfg,line
 assert 'CONFIG_RISCV_BOOT_SPINWAIT=y' not in cfg
 image_cfg=subprocess.check_output(['sh','/home/suat/nexst/work_farm/software/linux/scripts/extract-ikconfig',str(P/'build/Image')],text=True).splitlines()
 for line in ['CONFIG_SMP=y','CONFIG_NR_CPUS=2','CONFIG_HOTPLUG_CPU=y','CONFIG_RISCV_SBI=y']:assert line in image_cfg,line
 bundle=json.loads((P/'build/boot_bundle/bundle.json').read_text())

 o=json.loads((P/'software/opensbi-config.json').read_text());oc=(P/'build/opensbi/platform/generic/kconfig/.config').read_text().splitlines()
 for line in o['required_config']+['CONFIG_SBI_ECALL_HSM=y']:assert line in oc,line
 x='/home/suat/nexst-uvhs2/airan_soc/software/oai_rfsim/cross-tools/bin/riscv64-conda-linux-gnu-nm';symbols=subprocess.check_output([x,str(P/'build/fw_jump.elf')],text=True)
 for symbol in ['sbi_hsm_hart_start','sbi_hsm_hart_stop','fdt_ipi_mswi','fdt_timer_mtimer']:assert symbol in symbols
 boot=(P/'build/bootram-smp-64k.bin').read_bytes();assert len(boot)==65536 and boot[0x7e00:]==bytes(65536-0x7e00)
 assert (P/'build/fw_jump.bin').stat().st_size<0x200000
 return {'offline_configuration_crosscheck_pass':True,'cpu_rtl_generated':True,'hart_ids':[0,1],'plic_source_count':66,'kernel_smp_config_verified':True,'kernel_image_built':(P/'build/Image').is_file(),'opensbi_hsm_config_and_symbols_verified':True,'boot_binary_interleaving_test':'separate test_boot_binary.py; tiny interpreter, not full CPU model','control_rtl_simulation':'separate run_control.sh','wrapper_test':'actual ABI surrogate wiring and structural elaboration, not CPU execution','fpga_compiled':False,'fpga_timing_verified':False,'board_boot_verified':False,'source_cpu_warnings':168,'artifact_hashes':{f:h(P/'build'/f) for f in ['bootram-smp-64k.bin','fw_jump.bin','fw_jump.elf','airan-smp.dtb']}}
if __name__=='__main__':
 r=verify();(P/'build/offline_status.json').write_text(json.dumps(r,indent=2)+'\n');print('SMP_OFFLINE_CROSS_LAYER_CONFIGURATION_PASS',r)
