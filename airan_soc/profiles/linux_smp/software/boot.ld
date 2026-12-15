OUTPUT_ARCH(riscv)
ENTRY(_start)
PHDRS { rom PT_LOAD FLAGS(5); }
SECTIONS {
 . = 0x10000000;
 .text : { *(.text.init) *(.text*) } :rom
 .rodata : { *(.rodata*) } :rom
 /DISCARD/ : { *(.comment) *(.riscv.attributes) }
 ASSERT(. < 0x10007e00, "SMP boot code overlaps synchronization/status records")
}
