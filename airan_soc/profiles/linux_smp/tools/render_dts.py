"""Generate SMP DTS only after validating actual generator interrupt topology."""
from pathlib import Path
import subprocess,json,hashlib,re,resource
from dtb import read_dtb,cells,strings
P=Path(__file__).resolve().parents[1]
DTC='/home/suat/vivado-2024-2/Vivado/2024.2/bin/dtc'
def main(raw):
 raw=Path(raw);dtb=P/'build/generated-topology.dtb'
 # The generator merges two BEUs into one malformed node with a two-cell
 # interrupt-parent. Preserve raw evidence; omit this unmapped debug-only node
 # from the intermediate topology parse, not from the actual hardware.
 source=raw.read_text()
 sanitized,n=re.subn(r'(?:\w+:\s*)*bus-error-unit\s*\{.*?\};','',source,flags=re.S)
 assert n==1,'Review changed generated BEU topology'
 sanitized=sanitized.replace('timebase-frequency;','timebase-frequency = <1000000>;')
 temporary=P/'build/generated-topology-sanitized.dts';temporary.write_text(sanitized)
 subprocess.run([DTC,'-I','dts','-O','dtb','-o',str(dtb),str(temporary)],check=True,stderr=(P/'build/generated-topology-dtc.log').open('w'),preexec_fn=lambda:resource.setrlimit(resource.RLIMIT_CORE,(0,0)))
 nodes=read_dtb(dtb);cpu_paths=sorted(k for k,v in nodes.items() if v.get('device_type')==b'cpu\0')
 assert len(cpu_paths)==2
 ids=[cells(nodes[k]['reg'])[0] for k in cpu_paths];assert ids==[0,1]
 ph=[]
 for k in cpu_paths:
  c=[v for path,v in nodes.items() if path.startswith(k+'/') and v.get('compatible')==b'riscv,cpu-intc\0'];assert len(c)==1;ph.append(cells(c[0]['phandle'])[0])
 def compat(name):
  found=[v for v in nodes.values() if name in strings(v.get('compatible',b''))];assert len(found)==1,name;return found[0]
 clint=compat('riscv,clint0');plic=compat('riscv,plic0')
 assert cells(clint['interrupts-extended'])==[ph[0],3,ph[0],7,ph[1],3,ph[1],7]
 assert cells(plic['interrupts-extended'])==[ph[0],11,ph[0],9,ph[1],11,ph[1],9]
 ndev=cells(plic['riscv,ndev'])[0];assert 64<=ndev<1024
 initrd=Path('/home/suat/nexst-uvhs2/airan_soc/software/pcie_network/boot-profile/software/linux_boot/out/initrd-pcie.cpio.gz');end=0x90000000+initrd.stat().st_size
 text='''/dts-v1/;
/ {
 #address-cells = <2>; #size-cells = <2>;
 compatible = "airan,uvhs2-xsai", "freechips,rocketchip-unknown-dev";
 model = "XiangShan MinimalMatrixConfig two-hart offline candidate";
 aliases { serial0 = &uart0; };
 chosen { stdout-path = "serial0:115200n8";
  bootargs = "earlycon console=ttyUL0,115200 rdinit=/init loglevel=8 maxcpus=2";
  linux,initrd-start = <0 0x90000000>; linux,initrd-end = <0 INITRD_END>;
 };
 cpus { #address-cells = <1>; #size-cells = <0>; timebase-frequency = <1000000>;
'''
 for h in ids:
  text+='''  cpu%d: cpu@%d { device_type = "cpu"; compatible = "ICT,xiangshan", "riscv";
   reg = <%d>; status = "okay"; clock-frequency = <50000000>;
   // Conservative ISA advertisement. Do not advertise generated sv50.
   riscv,isa = "rv64imafdc_zicntr_zicsr_zifencei_zihpm"; mmu-type = "riscv,sv48";
   cpu%d_intc: interrupt-controller { #address-cells = <0>; #interrupt-cells = <1>;
    compatible = "riscv,cpu-intc"; interrupt-controller;
   };
  };
'''%(h,h,h,h)
 text+='''  cpu-map { cluster0 { core0 { cpu = <&cpu0>; }; core1 { cpu = <&cpu1>; }; }; };
 };
 memory@80000000 { device_type = "memory"; reg = <0 0x80000000 0 0x40000000>; };
 reserved-memory { #address-cells = <2>; #size-cells = <2>; ranges;
  pcie-dma@c1000000 { reg = <0 0xc1000000 0 0x01000000>; no-map; };
 };
 soc { #address-cells = <2>; #size-cells = <2>; compatible = "simple-bus"; ranges;
  clint@38000000 { compatible = "riscv,clint0"; reg = <0 0x38000000 0 0x10000>;
   interrupts-extended = <&cpu0_intc 3 &cpu0_intc 7 &cpu1_intc 3 &cpu1_intc 7>;
  };
  plic: interrupt-controller@3c000000 { compatible = "riscv,plic0";
   #address-cells = <0>; #interrupt-cells = <1>; interrupt-controller;
   reg = <0 0x3c000000 0 0x04000000>;
   interrupts-extended = <&cpu0_intc 11 &cpu0_intc 9 &cpu1_intc 11 &cpu1_intc 9>;
   riscv,ndev = <NDEV>; riscv,max-priority = <7>;
  };
  uart0: serial@40600000 { compatible = "xlnx,xps-uartlite-1.00.a", "xlnx,opb-uartlite-1.00.b";
   reg = <0 0x40600000 0 0x10000>; clock-frequency = <50000000>; current-speed = <115200>;
   interrupt-parent = <&plic>; interrupts = <4>; xlnx,data-bits = <8>; xlnx,odd-parity = <0>; xlnx,use-parity = <0>;
  };
 };
};
'''
 text=text.replace('INITRD_END',hex(end)).replace('NDEV',str(ndev));dts=P/'software/airan-smp.dts';dts.write_text(text)
 subprocess.run([DTC,'-I','dts','-O','dtb','-o',str(P/'build/airan-smp.dtb'),str(dts)],check=True,stderr=(P/'build/smp-dtc.log').open('w'))
 proof={'generated_dts':str(raw),'generated_dts_sha256':hashlib.sha256(raw.read_bytes()).hexdigest(),'hart_ids':ids,'generated_plic_ndev':ndev,'clint_contexts':'hart0 mswi,mtimer; hart1 mswi,mtimer','plic_contexts':'hart0 M,S; hart1 M,S','uart_plic_source':4,'cpu_clock_hz':50000000,'timebase_hz':1000000,'mmu_type_override':'sv48 from EnableSv48=true; generated sv50 describes internal guest-physical width and is not a valid Linux MMU type','isa_policy':'Conservative proven base; optional/new extensions not advertised','generated_dts_corrections':['Set nonempty timebase','Do not propagate generated sv50 MMU string','Omit malformed unmapped merged BEU node; keep actual PLIC ndev including BEU sources'],'board_boot_verified':False}
 (P/'build/interrupt_topology.json').write_text(json.dumps(proof,indent=2)+'\n');print('SMP_DT_GENERATED_TOPOLOGY_MATCH_PASS',ids,ndev)
if __name__=='__main__':
 import sys
 main(sys.argv[1])
