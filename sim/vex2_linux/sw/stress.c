// Copyright 2026 Politecnico di Milano.
// Solderpad Hardware License, Version 0.51, see LICENSE for details.
//
// Coherence and memory stress of the VexiiRiscv Linux cluster, M mode, all harts, no OpenSBI.
// Runs in xcelium (make TEST=sw/stress.c) and on the board (stress.bin at 0x1000_1000, see make stress-bin).
// Every hart, in a random mix:
//   - SHARED: false sharing. Word w of every 64 B line of a region larger than the L2 belongs to hart
//     w % NUM_HARTS: a hart checks its words still hold its last write, then writes new ones. The lines bounce
//     between the D$ and are evicted from the L2 to the HBM
//   - RO: read only region with an address pattern, read at random (transient wrong read data)
//   - CODE: 1024 functions, one per 64 B line (64 KiB of code), called at random, each returns its index
//     (I$ refills under D$ traffic)
//   - AMO: amoadd on a shared counter
// Any exception is reported with mcause, mepc, mtval and the word at mepc read as data.
// Progress every round on the UART (hart 0), end: "STRESS PASS" / "STRESS FAIL" and tohost (1 = pass).
// Author: Andrea Motta

#include <stdint.h>
#include "uart.h"

#ifndef NUM_HARTS
#define NUM_HARTS 1
#endif
#ifndef STRESS_ROUNDS           // rounds of STRESS_ITERS operations per hart
#define STRESS_ROUNDS 2
#endif
#ifndef STRESS_ITERS
#define STRESS_ITERS 2000
#endif
#ifndef STRESS_SHARED_KB        // > L2 (64 KiB) to have L2 evictions
#define STRESS_SHARED_KB 128
#endif
#ifndef STRESS_RO_KB
#define STRESS_RO_KB 128
#endif
#ifndef UART_CLK                // 47923200 for bitstreams with the old apb_uart divisor (divisor + 1)
#define UART_CLK 50000000
#endif

// region bases, e.g. -DSHARED_BASE=0x3FFF0000u: across 0x4000_0000 (two HBM channels in
// the four channel top, where R bursts of S00 and S01 were interleaved)
#ifndef SHARED_BASE
#define SHARED_BASE 0x11000000u
#endif
#ifndef RO_BASE
#define RO_BASE     0x12000000u
#endif
#define LINES       (STRESS_SHARED_KB * 1024 / 64)
#define FUNCS       1024
#define RO_PATTERN(a) ((a) ^ 0x5A5AC3C3u)

// 1024 functions, one per 64 B line: li a0, i; ret
__asm__(
    "  .section .text.stress_funcs, \"ax\"\n"
    "  .balign 64\n"
    "  .globl stress_funcs\n"
    "stress_funcs:\n"
    "  .set i, 0\n"
    "  .rept 1024\n"
    "  .balign 64\n"
    "  li a0, i\n"
    "  ret\n"
    "  .set i, i + 1\n"
    "  .endr\n"
    "  .text\n");
extern char stress_funcs[];

static uint8_t           seq[NUM_HARTS][LINES];     // last value written by each hart in each line
static volatile uint32_t amo_counter;
static volatile uint32_t ops[NUM_HARTS][4];
static volatile uint32_t errors;
static volatile uint32_t err_info[4];                // first error: kind, address, expected, got
static volatile uint32_t round_done[NUM_HARTS];
static volatile uint32_t ro_ready;

static void report_error(uint32_t kind, uint32_t addr, uint32_t exp, uint32_t got)
{
    if (__atomic_fetch_add(&errors, 1, __ATOMIC_RELAXED) == 0) {
        err_info[1] = addr; err_info[2] = exp; err_info[3] = got;
        __atomic_store_n(&err_info[0], kind, __ATOMIC_RELEASE);
    }
}

static inline uint32_t shared_value(uint32_t h, uint32_t line, uint32_t w, uint32_t s)
{
    return (h << 28) ^ (line << 8) ^ (w << 4) ^ s ^ 0x13579BDFu;
}

static inline uint32_t xorshift(uint32_t *s)
{
    uint32_t x = *s;
    x ^= x << 13; x ^= x >> 17; x ^= x << 5;
    return *s = x;
}

__attribute__((interrupt("machine"), aligned(4))) static void stress_trap(void)
{
    uint32_t cause, epc, tval, h;
    asm volatile("csrr %0, mcause" : "=r"(cause));
    asm volatile("csrr %0, mepc" : "=r"(epc));
    asm volatile("csrr %0, mtval" : "=r"(tval));
    asm volatile("csrr %0, mhartid" : "=r"(h));
    report_error(5, epc, cause, tval);
    print_uart("\nSTRESS EXCEPTION hart "); print_uart_int(h);
    print_uart(" mcause "); print_uart_int(cause);
    print_uart(" mepc "); print_uart_int(epc);
    print_uart(" mtval "); print_uart_int(tval);
    print_uart(" [mepc] "); print_uart_int(*(volatile uint32_t *)epc);
    print_uart("\nSTRESS FAIL\n");
    for (;;) asm volatile("wfi");
}

static void stress(uint32_t h)
{
    uint32_t rnd = 0x9E3779B9u * (h + 1);
    for (uint32_t r = 1; r <= STRESS_ROUNDS; r++) {
        for (uint32_t i = 0; i < STRESS_ITERS; i++) {
            uint32_t x = xorshift(&rnd);
            switch (x & 3) {
            case 0: {   // SHARED: check own words, write new ones
                uint32_t line = (x >> 8) % LINES;
                volatile uint32_t *p = (volatile uint32_t *)(SHARED_BASE + line * 64);
                uint32_t s = seq[h][line];
                for (uint32_t w = h; w < 16; w += NUM_HARTS) {
                    uint32_t exp = s ? shared_value(h, line, w, s) : 0;
                    uint32_t got = p[w];
                    if (got != exp) report_error(1, (uint32_t)&p[w], exp, got);
                }
                s = (uint8_t)(s + 1) ? (uint8_t)(s + 1) : 1;
                for (uint32_t w = h; w < 16; w += NUM_HARTS) p[w] = shared_value(h, line, w, s);
                seq[h][line] = s;
                break;
            }
            case 1: {   // RO
                uint32_t a = RO_BASE + ((x >> 4) % (STRESS_RO_KB * 256)) * 4;
                uint32_t got = *(volatile uint32_t *)a;
                if (got != RO_PATTERN(a)) report_error(2, a, RO_PATTERN(a), got);
                break;
            }
            case 2: {   // CODE
                uint32_t f = (x >> 8) % FUNCS;
                uint32_t got = ((uint32_t (*)(void))(stress_funcs + 64 * f))();
                if (got != f) report_error(3, (uint32_t)(stress_funcs + 64 * f), f, got);
                break;
            }
            default:    // AMO
                __atomic_fetch_add(&amo_counter, 1, __ATOMIC_RELAXED);
            }
            ops[h][x & 3]++;
        }
        __atomic_store_n(&round_done[h], r, __ATOMIC_RELEASE);
        if (h == 0) {
            for (uint32_t o = 1; o < NUM_HARTS; o++) while (__atomic_load_n(&round_done[o], __ATOMIC_ACQUIRE) < r) ;
            print_uart("round "); print_uart_int(r);
            print_uart(" errors "); print_uart_int(errors);
            print_uart("\n");
            if (errors) {
                print_uart("first error kind "); print_uart_int(err_info[0]);
                print_uart(" addr "); print_uart_int(err_info[1]);
                print_uart(" expected "); print_uart_int(err_info[2]);
                print_uart(" got "); print_uart_int(err_info[3]);
                print_uart("\n");
            }
        }
    }
}

void secondary_main(void)
{
    uint32_t h;
    asm volatile("csrr %0, mhartid" : "=r"(h));
    asm volatile("csrw mtvec, %0" :: "r"(stress_trap));
    while (!__atomic_load_n(&ro_ready, __ATOMIC_ACQUIRE)) ;
    if (h < NUM_HARTS) stress(h);
}

int main(void)
{
    asm volatile("csrw mtvec, %0" :: "r"(stress_trap));
    init_uart(UART_CLK, 115200);
    print_uart("STRESS harts "); print_uart_int(NUM_HARTS);
    print_uart(" shared KiB "); print_uart_int(STRESS_SHARED_KB);
    print_uart(" iters "); print_uart_int(STRESS_ITERS);
    print_uart(" rounds "); print_uart_int(STRESS_ROUNDS);
    print_uart("\n");
    // shared lines: 0 (never written), read only pattern
    for (uint32_t a = SHARED_BASE; a < SHARED_BASE + STRESS_SHARED_KB * 1024; a += 4) *(volatile uint32_t *)a = 0;
    for (uint32_t a = RO_BASE; a < RO_BASE + STRESS_RO_KB * 1024; a += 4) *(volatile uint32_t *)a = RO_PATTERN(a);
    __atomic_store_n(&ro_ready, 1, __ATOMIC_RELEASE);
    stress(0);
    for (uint32_t o = 1; o < NUM_HARTS; o++) while (round_done[o] < STRESS_ROUNDS) ;
    uint32_t total = 0;
    for (uint32_t o = 0; o < NUM_HARTS; o++) total += ops[o][3];
    if (amo_counter != total) report_error(4, (uint32_t)&amo_counter, total, amo_counter);
    print_uart("ops shared/ro/code/amo hart 0: ");
    for (int k = 0; k < 4; k++) { print_uart_int(ops[0][k]); print_uart(" "); }
    print_uart("\n");
    print_uart(errors ? "STRESS FAIL\n" : "STRESS PASS\n");
    // the testbench also checks the last DRAM line (check_dram_windows of test.c)
    *(volatile uint32_t *)0xFFFFFFC0u = 0xD0000000u ^ 0xFFFFFFC0u;
    asm volatile("cbo.flush 0(%0)" :: "r"(0xFFFFFFC0u) : "memory");
    return errors ? 2 : 1;
}
