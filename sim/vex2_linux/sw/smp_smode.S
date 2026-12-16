# Copyright 2026 Politecnico di Milano.
# Solderpad Hardware License, Version 0.51, see LICENSE for details.
#
# S mode entry of smp_smode.c, loaded at the kernel address (OpenSBI FW_JUMP_ADDR): the boot hart comes from
# OpenSBI (a0 = hartid, a1 = fdt), the others from sbi_hart_start (a0 = hartid, a1 = opaque).
# 16 KiB stack per hart. The boot hart clears the bss.
    .section .text.start
    .global _start
_start:
    .option push
    .option norelax
    la      gp, __global_pointer$
    .option pop
    la      sp, _stack_top
    slli    t0, a0, 14
    sub     sp, sp, t0
    csrw    sscratch, zero
    la      t0, boot_done
    lw      t1, 0(t0)
    bnez    t1, 2f
    la      t0, __bss_start
    la      t1, __bss_end
1:  bgeu    t0, t1, 2f
    sw      zero, 0(t0)
    addi    t0, t0, 4
    j       1b
2:  call    smain
3:  wfi
    j       3b

# pte test: for each of a2 entries {load va, store va, value} of a0, two results to a1: the loaded word and the
# store readback. A faulting access is skipped by the trap handler (the register keeps 0xdead) or retried.
# Runs in S mode (SUM on) or in U mode through the user alias of this megapage: then ra = u_ecall
    .text
    .global u_check, u_ecall
u_check:
1:  beqz    a2, 2f
    lw      t0, 0(a0)
    lw      t1, 4(a0)
    lw      t3, 8(a0)
    li      t2, 0xdead
    lw      t2, 0(t0)
    sw      t2, 0(a1)
    sw      t3, 0(t1)
    li      t2, 0xdead
    lw      t2, 0(t1)
    sw      t2, 4(a1)
    addi    a0, a0, 12
    addi    a1, a1, 8
    addi    a2, a2, -1
    j       1b
2:  ret
u_ecall:
    ecall
