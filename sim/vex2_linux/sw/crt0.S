# VexiiRiscv Linux cluster test payload entry, jumped to by bootrom_vex2_linux at 0x1001_0000 by every
# hart with a0 = mhartid. Hart 0 clears the bss, then releases the other harts (secondary_main) and
# runs main; the result of main is reported to the testbench in tohost.
  .section .text.init
  .globl _start
_start:
// stack: 16 KiB per hart below _stack_top
  csrr    t0, mhartid
  la      sp, _stack_top
  slli    t1, t0, 14
  sub     sp, sp, t1
  bnez    t0, secondary
// clear bss
  la      t0, _bss_start
  la      t1, _bss_end
1:
  bgeu    t0, t1, 2f
  sw      zero, 0(t0)
  addi    t0, t0, 4
  j       1b
2:
// release the other harts (boot_go is in .data, not cleared)
  fence
  la      t0, boot_go
  li      t1, 1
  sw      t1, 0(t0)
  call    main
// report the result to the testbench: write-back D$ and L2, flush the tohost line to the HBM
  la      t0, tohost
  sw      a0, 0(t0)
  cbo.flush 0(t0)
  fence
3:
  j       3b

secondary:
  la      t0, boot_go
4:
  lw      t1, 0(t0)
  beqz    t1, 4b
  fence
  call    secondary_main
5:
  wfi
  j       5b

  .section .data
  .globl boot_go
  .align 6
boot_go:
  .word 0
