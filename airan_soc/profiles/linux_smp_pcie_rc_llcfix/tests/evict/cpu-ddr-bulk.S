/* Cold boot only: both harts share one Boot RAM image, reset and RTC.
 * Reload the zero-padded 64KiB image before every hardware reset/release.
 * Each hart configures its own PMA; ONLY hart0 updates shared MM-PMA.
 * No stack and no AMOs are used in uncached Boot RAM.
 */
.option norvc
.option norelax
.section .text.init,"ax"
.globl _start
_start:
 csrw mie, zero
 csrw satp, zero
 csrr s2, mhartid
 li s0, 0x10007e00
 andi t0, s2, 1
 slli t0, t0, 6
 add s0, s0, t0
 li s1, 1
 li t0, 2
 bgeu s2, t0, fail
 la t0, trap
 csrw mtvec, t0
 /* Per-hart CSR PMA, unused highest-priority entry0. */
 csrr t0, 0x7c0
 andi t2, t0, 255
 bnez t2, fail
 li t1, 0x287fffff
 csrw 0x7c8, t1
 ori t0, t0, 0x1b
 csrw 0x7c0, t0
 li s1, 2
 csrr t2, 0x7c0
 bne t0, t2, fail
 li s1, 3
 csrr t2, 0x7c8
 bne t1, t2, fail
 bnez s2, wait_mm_ready
 /* Shared SoC MM-PMA must not be initialized by both harts. */
 li s1, 4
 li t3, 0x38021000
 ld t0, 0(t3)
 andi t2, t0, 255
 bnez t2, fail
 sd t1, 0x400(t3)
 ori t0, t0, 0x1b
 sd t0, 0(t3)
 fence iorw, iorw
 li s1, 5
 ld t2, 0(t3)
 bne t0, t2, fail
 li s1, 6
 ld t2, 0x400(t3)
 bne t1, t2, fail
 li t3, 0x10007e80
 li t0, 0x4d4d5031
 fence iorw, iorw
 sd t0, 0(t3)
 j record_ready
wait_mm_ready:
 li s1, 7
 li t3, 0x10007e80
 li t4, 0x4d4d5031
 li t5, 0x504d4146
 li t6, 0x1000000
1:
 ld t0, 0(t3)
 beq t0, t5, fail
 beq t0, t4, record_ready
 addi t6, t6, -1
 bnez t6, 1b
 j fail
record_ready:
 fence iorw, iorw
 sfence.vma
 fence.i
 sd s2, 8(s0)
 csrr t0, 0x7c8
 sd t0, 16(s0)
 csrr t0, 0x7c0
 sd t0, 24(s0)
 li t0, 0x504d4131
 fence iorw, iorw
 sd t0, 0(s0)
 bnez s2, wait_global_release
 /* Wait for hart1's actual PMA verification, not just reset release. */
 li s1, 8
 li t3, 0x10007e40
 li t4, 0x504d4131
 li t5, 0x504d4146
 li t6, 0x1000000
2:
 ld t0, 0(t3)
 beq t0, t5, fail
 beq t0, t4, publish_release
 addi t6, t6, -1
 bnez t6, 2b
 j fail
publish_release:
 li s1, 11
 airan_init_rc_bdf
 li t3, 0x10007f00
 li t1, 0x287fffff
 sd t1, 8(t3)
 fence iorw, iorw
 sd t4, 0(t3)
 j enter_sbi
wait_global_release:
 li s1, 9
 li t3, 0x10007f00
 li t4, 0x504d4131
 li t5, 0x504d4146
 li t6, 0x1000000
3:
 ld t0, 0(t3)
 beq t0, t5, fail
 beq t0, t4, enter_sbi
 addi t6, t6, -1
 bnez t6, 3b
 j fail
enter_sbi:
 /* Each hart gets a separate 8 MiB span in each address band. */
 la t0, trap
 csrw mtvec, t0
 li s1, 12
 slli s3, s2, 23
 li s4, 0x9d000000
 jal ra, bulk
 li s1, 13
 li s4, 0xad000000
 jal ra, bulk
 li s1, 14
 li s4, 0xbd000000
 jal ra, bulk
 li t0, 0x75
 sw t0, 52(s0)
 fence iorw, iorw
90:
 wfi
 j 90b
bulk:
 sw s1, 52(s0)
 fence iorw, iorw
 add t0, s4, s3
 li t1, 0x800000
 add t1, t0, t1
 mv t2, t0
 li a3, 0x513e76ba280d44c7
91:
 xor a4, t0, a3
 sd a4, 0(t0)
 addi t0, t0, 8
 bltu t0, t1, 91b
 fence rw, rw
 addi a5, s1, 0x20
 sw a5, 52(s0)
 fence iorw, iorw
 mv t0, t2
92:
 xor a4, t0, a3
 ld a5, 0(t0)
 bne a4, a5, bad_bulk
 addi t0, t0, 8
 bltu t0, t1, 92b
 fence rw, rw
 li a5, 0x40
 add a5, a5, s1
 sw a5, 52(s0)
 fence iorw, iorw
 ret
bad_bulk:
 li t1, 0x10007d00
 slli t2, s2, 6
 add t1, t1, t2
 sd t0, 0(t1)
 sd a4, 8(t1)
 sd a5, 16(t1)
 sd s1, 24(t1)
 fence iorw, iorw
 sd t0, 56(s0)
 j fail
probe_not_reached:
 fence iorw, iorw
 mv a0, s2
 li a1, 0x88000000
 li a2, 0
 li t0, 0x80000000
 jr t0
trap:
 csrr t0, mcause
 sd t0, 32(s0)
 csrr t0, mtval
 sd t0, 40(s0)
 li s1, 10
fail:
 sd s1, 48(s0)
 li t0, 0x504d4146
 sd t0, 0(s0)
 li t1, 0x10007e80
 sd t0, 0(t1)
 li t1, 0x10007f00
 sd t0, 0(t1)
 fence iorw, iorw
4: wfi
 j 4b
