/* QDMA PF0 outbound AXI 0x70000000-0x77ffffff maps to PCIe 0-0x07ffffff.
 * Entry zero covers the entire 128 MiB AXI BAR. Program before PCI enumeration.
 * PG344 requires six ordered writes, including zero for unused fields.
 * Clobbers t0, t2 and t3. The caller supplies the boot failure stage in s1.
 */
.macro airan_init_rc_bdf
 li t0, 0x78002420
 sw zero, 0(t0)
 sw zero, 4(t0)
 sw zero, 8(t0)
 sw zero, 12(t0)
 li t2, -0x3fff8000
 sw t2, 16(t0)
 sw zero, 20(t0)
 fence iorw,iorw
 lw t3, 16(t0)
 bne t2, t3, fail
.endm
