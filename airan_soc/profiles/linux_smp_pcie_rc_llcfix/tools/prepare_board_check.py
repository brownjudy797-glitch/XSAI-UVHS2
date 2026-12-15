"""Prepare standalone bulk-only entry point. Does not connect or download."""
from pathlib import Path
from hashlib import sha256
root=Path(__file__).resolve().parents[1]
probe=root/'tests/evict/bootram.bin.dma.bin'
assert sha256(probe.read_bytes()).hexdigest()=='ee978c3fadfb67364aa26b1e767df53ae24b683c16a212524dc601b71ff63e3c'
assert (root/'tests/evict/cpu-ddr-bulk.bin').read_bytes().ljust(65536,b'\0')==probe.read_bytes()
s=(root/'uvhs/run_f0.tcl').read_text()
assert s.count('uvhs boot_linux.tcl')==1
s=s.replace('uvhs boot_linux.tcl','uvhs boot_stress.tcl').replace('vwait ::direct_rc_session_done','')
common=(root.parent/'linux_pcie_rc/uvhs/boot_linux.tcl').read_text()
common=common[:common.index('set image_dir ')]
shared=(root/'uvhs/boot_linux.tcl').read_text()
shared=shared[:shared.index('try {')]
stress=shared+common+"""
set binary [file join $profile tests evict bootram.bin.dma.bin]
if {[lindex [exec sha256sum $binary] 0] ne "ee978c3fadfb67364aa26b1e767df53ae24b683c16a212524dc601b71ff63e3c"} {error "Test image changed"}
airan_write_verify_image_chunked $control 0 $binary bootram_bulk $timeout
set ::airan_cpu_image_verified 1
source [file join $profile uvhs check_bulk.tcl]
airan_set_cpu_hold $control 0 $timeout
after 2500
verify_hart_bulk $control $timeout
airan_set_cpu_hold $control 1 $timeout
"""
(root/'uvhs/boot_stress.tcl').write_text(stress)
(root/'uvhs/run_f0_stress.tcl').write_text(s)
