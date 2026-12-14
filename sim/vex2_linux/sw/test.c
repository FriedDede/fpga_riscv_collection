// VexiiRiscv Linux cluster (vex2_linux) smoke test:
// - DRAM: the four HBM windows of the 3.75 GiB DRAM (0x1000_0000 - 0xFFFF_FFFF), written, flushed
//   (cbo.flush through the D$ and the L2) and read back from the HBM
// - atomics (amo*.w, lr/sc)
// - harts: coherent shared counters (amoadd, lr/sc) and message passing, CLINT IPI to the other harts
// - time csr (CLINT mtime), ecall, CLINT software and timer interrupts
// - PLIC: UART interrupt (source 1) to the machine context of hart 0
// - S mode with the Sv32 MMU: megapage mapping, ecall from S
// Returns 1 on success, 0x100 | failed checks mask otherwise (written to tohost by crt0).
#include <stdint.h>
#include "uart.h"
#include "platform.h"

// bootrom_u55/src/uart.c
void write_reg_u8(uintptr_t addr, uint8_t value);
uint8_t read_reg_u8(uintptr_t addr);

#ifndef NUM_HARTS
#define NUM_HARTS 1
#endif

#define REG32(addr)        (*(volatile uint32_t *)(addr))
#define CLINT_MSIP(h)      (CLINT_BASE + CLINT_IPI_OFF + 4 * (h))
#define CLINT_MTIMECMP(h)  (CLINT_BASE + CLINT_TIMER_CMP_OFF + 8 * (h))
#define CLINT_MTIME        (CLINT_BASE + CLINT_TIMER_VAL_OFF)
// SiFive PLIC layout, context 2 * hart = M, 2 * hart + 1 = S
#define PLIC_PRIO(s)       (PLIC_BASE + 4 * (s))
#define PLIC_ENABLE(c)     (PLIC_BASE + 0x2000 + 0x80 * (c))
#define PLIC_THRESHOLD(c)  (PLIC_BASE + 0x200000 + 0x1000 * (c))
#define PLIC_CLAIM(c)      (PLIC_BASE + 0x200004 + 0x1000 * (c))
#define PLIC_SRC_UART      1

#define MIP_MSIP           (1u << 3)
#define MIP_MTIP           (1u << 7)
#define MIP_MEIP           (1u << 11)
#define MSTATUS_MIE        (1u << 3)
#define MSTATUS_MPP        (3u << 11)

#define ITER               200

static inline uint32_t hartid(void)
{
    uint32_t h;
    asm volatile ("csrr %0, mhartid" : "=r"(h));
    return h;
}

static void print_hex(const char *name, uint32_t v)
{
    print_uart(name);
    print_uart(" 0x");
    print_uart_int(v);
}

// -----------------
// traps
// -----------------
static volatile uint32_t ecalls_m, ecalls_s, timer_irqs, ext_irqs, ext_claim, bad_traps, bad_cause, bad_epc;
static volatile uint32_t soft_irqs[NUM_HARTS];

__attribute__((interrupt("machine"), aligned(4))) static void trap_handler(void)
{
    uint32_t mcause, mepc;
    asm volatile ("csrr %0, mcause" : "=r"(mcause));
    if (mcause == 0x80000007u) {            // machine timer: mask it
        asm volatile ("csrc mie, %0" :: "r"(MIP_MTIP));
        timer_irqs++;
    } else if (mcause == 0x80000003u) {     // machine software: clear msip of this hart
        uint32_t h = hartid();
        REG32(CLINT_MSIP(h)) = 0;
        soft_irqs[h]++;
    } else if (mcause == 0x8000000Bu) {     // machine external: claim, silence the UART, complete
        uint32_t id = REG32(PLIC_CLAIM(0));
        ext_claim = id;
        write_reg_u8(UART_INTERRUPT_ENABLE, 0x00);
        (void)read_reg_u8(UART_INTERRUPT_ENABLE);   // the write has reached the UART
        for (volatile int i = 0; i < 32; i++) {}    // the irq line low through the synchronizers
        REG32(PLIC_CLAIM(0)) = id;
        ext_irqs++;
    } else {
        asm volatile ("csrr %0, mepc" : "=r"(mepc));
        if (mcause == 11) {
            ecalls_m++;
        } else if (mcause == 9) {           // ecall from S: back to M mode after the ecall
            ecalls_s++;
            asm volatile ("csrs mstatus, %0" :: "r"(MSTATUS_MPP));
        } else {
            bad_traps++;
            bad_cause = mcause;
            bad_epc = mepc;
        }
        asm volatile ("csrw mepc, %0" :: "r"(mepc + 4));
    }
}

// -----------------
// DRAM windows
// -----------------
// first and last line of each 1 GiB HBM window (channel S00..S03), one line in the middle of the
// first window. The last line (0xFFFF_FFC0) is also checked in the HBM model by tb_vex2_linux
static const uint32_t dram_lines[] = {
    0x10800000u, 0x3FFFFFC0u, 0x40000000u, 0x7FFFFFC0u,
    0x80000000u, 0xBFFFFFC0u, 0xC0000000u, 0xFFFFFFC0u
};
#define NUM_LINES (sizeof(dram_lines) / sizeof(dram_lines[0]))

static uint32_t check_dram_windows(void)
{
    uint32_t fail = 0;
    for (unsigned i = 0; i < NUM_LINES; i++) {
        volatile uint32_t *p = (volatile uint32_t *)dram_lines[i];
        p[0]  = 0xD0000000u ^ dram_lines[i];
        p[15] = ~dram_lines[i];
    }
    // write the lines back to the HBM and drop them from the D$ and the L2: the loads below refill them
    for (unsigned i = 0; i < NUM_LINES; i++) {
        asm volatile ("cbo.flush 0(%0)" :: "r"(dram_lines[i]) : "memory");
        asm volatile ("cbo.inval 0(%0)" :: "r"(dram_lines[i]) : "memory");
    }
    asm volatile ("fence" ::: "memory");
    for (unsigned i = 0; i < NUM_LINES; i++) {
        volatile uint32_t *p = (volatile uint32_t *)dram_lines[i];
        if (p[0] != (0xD0000000u ^ dram_lines[i]) || p[15] != ~dram_lines[i]) fail |= 1u << i;
    }
    print_hex("dram windows, failed lines", fail);
    print_uart("\n");
    return fail ? 1 : 0;
}

// -----------------
// atomics
// -----------------
static volatile uint32_t amo_word __attribute__((aligned(64)));

static uint32_t check_atomics(void)
{
    uint32_t old, sc, fail = 0;
    amo_word = 5;
    asm volatile ("amoadd.w %0, %2, (%1)" : "=r"(old) : "r"(&amo_word), "r"(3) : "memory");
    if (old != 5 || amo_word != 8) fail |= 1;
    asm volatile ("amoswap.w %0, %2, (%1)" : "=r"(old) : "r"(&amo_word), "r"(0x100) : "memory");
    if (old != 8 || amo_word != 0x100) fail |= 2;
    asm volatile ("amoor.w %0, %2, (%1)" : "=r"(old) : "r"(&amo_word), "r"(0x3) : "memory");
    if (old != 0x100 || amo_word != 0x103) fail |= 4;
    asm volatile ("amomaxu.w %0, %2, (%1)" : "=r"(old) : "r"(&amo_word), "r"(0x1000) : "memory");
    if (old != 0x103 || amo_word != 0x1000) fail |= 8;
    // lr/sc: succeeds within a few retries (an sc may fail spuriously: VexiiRiscv grants a new
    // reservation only some cycles after the previous one, for the forward progress of the other harts)
    int tries = 0;
    do {
        asm volatile ("lr.w %0, (%2)\n sc.w %1, %3, (%2)" : "=&r"(old), "=&r"(sc) : "r"(&amo_word), "r"(0x2000) : "memory");
    } while (sc != 0 && ++tries < 100);
    if (old != 0x1000 || sc != 0 || amo_word != 0x2000) fail |= 16;
    // sc without reservation fails
    asm volatile ("sc.w %0, %2, (%1)" : "=&r"(sc) : "r"(&amo_word), "r"(0x3000) : "memory");
    if (sc == 0 || amo_word != 0x2000) fail |= 32;
    print_hex("atomics lr/sc tries", tries);
    print_hex(" fail", fail);
    print_uart("\n");
    return fail ? 1 : 0;
}

// -----------------
// harts
// -----------------
static volatile uint32_t amo_counter  __attribute__((aligned(64)));
static volatile uint32_t lrsc_counter __attribute__((aligned(64)));
static volatile uint32_t harts_done   __attribute__((aligned(64)));
static volatile uint32_t msg[16]      __attribute__((aligned(64)));
static volatile uint32_t msg_flag     __attribute__((aligned(64)));

static void lrsc_inc(volatile uint32_t *p)
{
    uint32_t tmp, fail;
    asm volatile (
        "1: lr.w   %0, (%2)\n"
        "   addi   %0, %0, 1\n"
        "   sc.w   %1, %0, (%2)\n"
        "   bnez   %1, 1b\n"
        : "=&r"(tmp), "=&r"(fail) : "r"(p) : "memory");
}

static void shared_work(uint32_t h)
{
    for (int i = 0; i < ITER; i++) {
        asm volatile ("amoadd.w zero, %1, (%0)" :: "r"(&amo_counter), "r"(1) : "memory");
        lrsc_inc(&lrsc_counter);
    }
    // message from hart 1 to hart 0 through the coherent D$
    if (h == 1) {
        for (int i = 0; i < 16; i++) msg[i] = 0xC0DE0000u | i;
        asm volatile ("fence w, w" ::: "memory");
        msg_flag = 1;
    }
}

// harts 1..N-1 (crt0): shared work, then wait for an IPI from hart 0
void secondary_main(void)
{
    uint32_t h = hartid();
    asm volatile ("csrw mtvec, %0" :: "r"(trap_handler));
    shared_work(h);
    asm volatile ("csrs mie, %0" :: "r"(MIP_MSIP));
    asm volatile ("csrs mstatus, %0" :: "r"(MSTATUS_MIE));
    while (!soft_irqs[h]) {}
    asm volatile ("csrc mstatus, %0" :: "r"(MSTATUS_MIE));
    asm volatile ("amoadd.w zero, %1, (%0)" :: "r"(&harts_done), "r"(1) : "memory");
}

static uint32_t check_harts(void)
{
    uint32_t fail = 0;
    shared_work(0);
    // IPI to every other hart: each one ends after its software interrupt
    for (uint32_t h = 1; h < NUM_HARTS; h++) REG32(CLINT_MSIP(h)) = 1;
    for (int i = 0; i < 1000000 && harts_done != NUM_HARTS - 1; i++) {}
    if (harts_done != NUM_HARTS - 1) fail |= 1;
    if (amo_counter != NUM_HARTS * ITER) fail |= 2;
    if (lrsc_counter != NUM_HARTS * ITER) fail |= 4;
    if (NUM_HARTS > 1) {
        if (!msg_flag) fail |= 8;
        asm volatile ("fence r, r" ::: "memory");
        for (int i = 0; i < 16; i++)
            if (msg[i] != (0xC0DE0000u | i)) fail |= 16;
        for (uint32_t h = 1; h < NUM_HARTS; h++)
            if (soft_irqs[h] != 1) fail |= 32;
    }
    print_hex("harts", NUM_HARTS);
    print_hex(" done", harts_done);
    print_hex(" amo", amo_counter);
    print_hex(" lrsc", lrsc_counter);
    print_hex(" fail", fail);
    print_uart("\n");
    return fail ? 1 : 0;
}

// -----------------
// time, ecall, CLINT interrupts
// -----------------
static uint32_t check_clint(void)
{
    uint32_t t0, t1, m, fail = 0;
    asm volatile ("csrr %0, time" : "=r"(t0));
    m = REG32(CLINT_MTIME);
    asm volatile ("csrr %0, time" : "=r"(t1));
    // rdtime follows mtime (clock domain crossing of the CLINT time, a few cycles late)
    if (!(t1 > t0 && m >= t0 && m <= t1 + 64)) fail |= 1;

    asm volatile ("ecall" ::: "memory");
    if (ecalls_m != 1) fail |= 2;

    // software interrupt of this hart
    asm volatile ("csrs mie, %0" :: "r"(MIP_MSIP));
    asm volatile ("csrs mstatus, %0" :: "r"(MSTATUS_MIE));
    REG32(CLINT_MSIP(0)) = 1;
    for (int i = 0; i < 1000 && !soft_irqs[0]; i++) {}
    if (soft_irqs[0] != 1) fail |= 4;

    // timer interrupt, mtimecmp a few ticks from now (mtimecmp is 0 at reset: high half first).
    // The CLINT mtimecmp is write only
    uint32_t now = REG32(CLINT_MTIME);
    uint32_t cmp = now + 500;
    REG32(CLINT_MTIMECMP(0) + 4) = 0xFFFFFFFFu;
    REG32(CLINT_MTIMECMP(0))     = cmp;
    REG32(CLINT_MTIMECMP(0) + 4) = 0;
    asm volatile ("csrs mie, %0" :: "r"(MIP_MTIP));
    for (int i = 0; i < 100000 && !timer_irqs; i++) {}
    asm volatile ("csrr %0, time" : "=r"(t1));
    if (timer_irqs != 1 || t1 < cmp) fail |= 16;
    asm volatile ("csrc mstatus, %0" :: "r"(MSTATUS_MIE));

    print_hex("time", t0);
    print_hex(" mtime", m);
    print_hex(" mtimecmp", cmp);
    print_hex(" fail", fail);
    print_uart("\n");
    return fail ? 1 : 0;
}

// -----------------
// PLIC
// -----------------
static uint32_t check_plic(void)
{
    uint32_t fail = 0;
    // UART (source 1) to the M context of hart 0
    REG32(PLIC_PRIO(PLIC_SRC_UART)) = 1;
    REG32(PLIC_ENABLE(0))           = 1u << PLIC_SRC_UART;
    REG32(PLIC_THRESHOLD(0))        = 0;
    if (REG32(PLIC_PRIO(PLIC_SRC_UART)) != 1 || REG32(PLIC_ENABLE(0)) != (1u << PLIC_SRC_UART)) fail |= 1;
    asm volatile ("csrs mie, %0" :: "r"(MIP_MEIP));
    asm volatile ("csrs mstatus, %0" :: "r"(MSTATUS_MIE));
    // transmitter holding register empty interrupt: raised when the TX FIFO drains
    write_reg_u8(UART_INTERRUPT_ENABLE, 0x02);
    for (int i = 0; i < 200000 && !ext_irqs; i++) {}
    asm volatile ("csrc mstatus, %0" :: "r"(MSTATUS_MIE));
    asm volatile ("csrc mie, %0" :: "r"(MIP_MEIP));
    if (ext_irqs != 1 || ext_claim != PLIC_SRC_UART) fail |= 2;
    print_hex("plic irqs", ext_irqs);
    print_hex(" claim", ext_claim);
    print_hex(" fail", fail);
    print_uart("\n");
    return fail ? 1 : 0;
}

// -----------------
// S mode, Sv32
// -----------------
#define PTE_V 0x01u
#define PTE_R 0x02u
#define PTE_W 0x04u
#define PTE_X 0x08u
#define PTE_A 0x40u
#define PTE_D 0x80u
#define VA_DATA 0x40000000u     // megapage mapped to PA_DATA
#define PA_DATA 0x10400000u

static uint32_t pt_root[1024] __attribute__((aligned(4096)));
static volatile uint32_t s_read;

// void run_in_s(void (*fn)(void)): runs fn in S mode, fn ends with an ecall that brings it back
// to M mode (trap_handler), then it returns here
void run_in_s(void (*fn)(void));
asm (
    "  .text\n"
    "  .align 2\n"
    "  .globl run_in_s\n"
    "run_in_s:\n"
    "  addi  sp, sp, -16\n"
    "  sw    ra, 12(sp)\n"
    "  csrw  mepc, a0\n"
    "  li    t0, 0x1800\n"
    "  csrc  mstatus, t0\n"
    "  li    t0, 0x0800\n"
    "  csrs  mstatus, t0\n"
    "  la    ra, 1f\n"
    "  mret\n"
    "1:\n"
    "  lw    ra, 12(sp)\n"
    "  addi  sp, sp, 16\n"
    "  ret\n"
);

__attribute__((noinline)) static void s_code(void)
{
    s_read = *(volatile uint32_t *)(VA_DATA + 0x100);
    *(volatile uint32_t *)(VA_DATA + 0x104) = 0x12345678u;
    asm volatile ("ecall" ::: "memory");
}

static uint32_t check_smode(void)
{
    uint32_t fail = 0, satp;
    // identity megapage of the payload (code, data, stacks, page table), VA_DATA -> PA_DATA
    pt_root[0x10000000u >> 22] = ((0x10000000u >> 12) << 10) | PTE_V | PTE_R | PTE_W | PTE_X | PTE_A | PTE_D;
    pt_root[VA_DATA >> 22]     = ((PA_DATA >> 12) << 10)     | PTE_V | PTE_R | PTE_W | PTE_A | PTE_D;
    *(volatile uint32_t *)(PA_DATA + 0x100) = 0x5EC0DE01u;
    *(volatile uint32_t *)(PA_DATA + 0x104) = 0;
    asm volatile ("fence" ::: "memory");
    satp = 0x80000000u | ((uint32_t)pt_root >> 12);
    asm volatile ("csrw satp, %0\n sfence.vma" :: "r"(satp) : "memory");
    run_in_s(s_code);
    asm volatile ("csrw satp, zero\n sfence.vma" ::: "memory");
    if (ecalls_s != 1) fail |= 1;
    if (s_read != 0x5EC0DE01u) fail |= 2;
    if (*(volatile uint32_t *)(PA_DATA + 0x104) != 0x12345678u) fail |= 4;
    print_hex("S mode ecalls", ecalls_s);
    print_hex(" read", s_read);
    print_hex(" fail", fail);
    print_uart("\n");
    return fail ? 1 : 0;
}

int main(void)
{
    uint32_t fail = 0;
    init_uart(CORE_CLK, UART_BAUD);
    print_uart("VexiiRiscv u55c Linux cluster\n");
    asm volatile ("csrw mtvec, %0" :: "r"(trap_handler));

    fail |= check_dram_windows() << 0;
    fail |= check_atomics()      << 1;
    fail |= check_harts()        << 2;
    fail |= check_clint()        << 3;
    fail |= check_plic()         << 4;
    fail |= check_smode()        << 5;
    if (bad_traps) {
        print_hex("unexpected traps", bad_traps);
        print_hex(" mcause", bad_cause);
        print_hex(" mepc", bad_epc);
        print_uart("\n");
        fail |= 1 << 6;
    }

    print_uart(fail ? "FAIL 0x" : "PASS 0x");
    print_uart_int(fail);
    print_uart("\n");
    // wait for the uart transmitter to be empty before ending the test
    while (!(read_reg_u8(UART_LINE_STATUS) & 0x40)) {}
    return fail ? (0x100 | fail) : 1;
}
