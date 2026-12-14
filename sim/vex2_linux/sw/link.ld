/* VexiiRiscv Linux cluster test payload: loaded in DRAM at the bootrom jump address of every hart.
   The HBM address of a byte is its physical address (u55_vex2_linux_top.sv) */
OUTPUT_ARCH("riscv")
ENTRY(_start)

SECTIONS
{
    /* checked by tb_vex2_linux */
    . = 0x10001000;
    .tohost : { tohost = .; LONG(0) }

    . = 0x10010000;
    .text.init : { *(.text.init) }
    .text : { *(.text*) }
    .rodata : { *(.rodata*) *(.srodata*) }
    .data : { *(.data*) *(.sdata*) }
    .bss : ALIGN(64) {
        _bss_start = .;
        *(.bss*) *(.sbss*) *(COMMON)
        . = ALIGN(64);
        _bss_end = .;
    }
    /* 16 KiB stack per hart below _stack_top, everything in the first 4 MiB megapage of the DRAM
       (identity mapped by the Sv32 check of test.c) */
    _stack_top = 0x10200000;
    ASSERT(_bss_end <= _stack_top - 16 * 1024 * 8, "payload overlaps the stacks")
}
