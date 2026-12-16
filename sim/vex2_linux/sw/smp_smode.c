// Copyright 2026 Politecnico di Milano.
// Solderpad Hardware License, Version 0.51, see LICENSE for details.
//
// S mode SMP test on top of OpenSBI (make opensbi-smp): the paths Linux uses on the second hart.
//   - HSM hart_start of hart 1
//   - SBI set_timer interrupts on every hart, waited for in wfi (the Linux idle loop)
//   - SBI send_ipi ping-pong between hart 0 and hart 1 (wfi wake up by SSIP)
//   - amoadd and lr/sc counters shared by the harts, under a periodic timer interrupt
//   - SBI remote sfence.vma and fence.i on all harts
//   - page tables written by hart 0 (left dirty in its D$) walked by the MMU of hart 1 (Sv32, fork + migrate)
//   - code written by hart 0 + SBI remote fence.i, executed by hart 1 (text patching, module loading)
//   - misaligned loads and stores in S mode with Sv32 on, on all harts at once: emulated by OpenSBI with MPRV
//     reads of the instruction and of the data through the MMU of the hart
//   - mm: fork/exec + context switch. Both harts run with Sv32 on (fetch, stack, interrupts through it) and every
//     iteration switch to a fresh root page table built in a recycled pool page (clear_page, copy of the global
//     kernel half from a template as pgd_alloc, a level 2 table of 4 KiB pages), on odd iterations built by the
//     other hart (migration). Then loads through the 16 "linear map" megapages and the 64 4 KiB pages, checked
//     against a pattern: a wrong translation or a page fault is reported with cause and stval
//   - pte: both harts in one address space (threads). Each iteration one hart changes 6 of 64 4 KiB PTEs (remap,
//     unmap, A/D cleared), then sfence.vma va + SBI remote sfence.vma of that page (flush_tlb_page). A/D faults
//     are fixed by the trap handler as Linux (amoor on the PTE, sfence.vma va, retry). Then every hart loads,
//     stores and reads back all pages, in U mode (sret through a user alias of the code, ecall back) or in S mode
//     with SUM (copy_from_user): a stale translation reads the old page, an unmapped page must fault
//   - idle: one hart writes IDLE_LINES data lines and IDLE_FUNCS one line functions (dirty in its D$), then sleeps
//     in wfi (only the IPI enabled, as an idle Linux CPU). Meanwhile the other hart checks the lines (probes to the
//     sleeping hart), fence.i and calls the functions (I$ refills of lines dirty in the other D$), overwrites a
//     third of the lines (ownership taken from the sleeping hart), then wakes it with an IPI: the woken hart checks
//     the overwritten lines. The roles swap every round
//   - flush: false sharing (the words of FL_LINES lines alternate between the harts, each one increments its own)
//     while fence.i, which writes back the whole D$ on VexiiRiscv, runs every few iterations on both harts (Linux:
//     local fence.i at the context switch, remote fence.i): every word is checked before each increment
//   - io: both harts at once read uncached registers with known values: UART LCR and IER (set by OpenSBI, not
//     changed afterwards) and bootrom words, a different mix per hart (two slaves, two harts, reads in flight
//     together on the one iobus): a response of the other hart or of the other slave reads as a wrong value
//   - share: the Linux scheduler pattern (cfs_rq->curr read back wrong under the runqueue lock). Each hart owns
//     SH_LINES lines: it stores sequence numbers with word, halfword and byte stores and reads them back at once,
//     while the other hart reads the same lines without lock (remote runqueue checks: probes to the owner's
//     dirty lines); the reader checks every word only grows within the round. Then a ticket spinlock as the
//     kernel one (amoadd, spin on the owner halfword, halfword store release) guards two structures, one with
//     the lock in its line and one with the lock in another line: under the lock the holder writes owner and
//     counter, neighbour fields, reads them back; the other hart reads them without lock meanwhile
// SMP_ROUNDS repetitions, a progress line every SMP_PRINT rounds.
// Result on the console (SBI legacy putchar): "SMP_SMODE_DONE PASS" or "SMP_SMODE_DONE FAIL <bits>".
// Author: Andrea Motta

#include <stdint.h>

#define NUM_HARTS   2
#define TIMER_ROUNDS 4
#define IPI_ROUNDS  16
#define AMO_ITERS   4000
#define LRSC_ITERS  2000
#define TICK        4000        // timer period, time CSR ticks
#define PT_ROUNDS   8
#define CODE_ROUNDS 6
#define PT_DATA     0x10800000  // + 4 MiB per round: the physical megapage behind VA 0x4000_0000
#define MIS_ITERS   64          // misaligned word store + load pairs per hart
#define MM_POOL_PA  0x12800000  // page table pool (identity megapage): MM_POOL x (root + level 2 table)
#define MM_POOL     16
#define MM_LIN_VA   0xC0000000  // the "linear map": MM_LIN_MP global megapages -> MM_LIN_PA
#define MM_LIN_PA   0x14000000
#define MM_LIN_MP   16
#define MM_LIN      64          // checked words per megapage
#define MM_USER_VA  0x00400000  // MM_USER 4 KiB pages (two level walk) -> MM_USER_PAGES pages at MM_USER_PA
#define MM_USER_PA  0x18000000
#define MM_USER_PAGES 256
#define MM_USER     64
#ifndef MM_ITERS                // root switches per hart per round
#define MM_ITERS    4
#endif
#define PTE_ROOT_PA (MM_POOL_PA + MM_POOL * 0x2000)  // the shared root and its level 2 table: pool slot MM_POOL
#define PTE_VA      0x00800000  // PTE_PAGES 4 KiB U pages -> the MM_USER_PA pages
#define PTE_PAGES   64
#define PTE_CHG     6           // PTEs changed per iteration
#define U_ALIAS     0x00C00000  // user alias of the code megapage 0x1040_0000 (U X W R)
#define UA(x)       ((uint32_t)(x) - 0x10400000 + U_ALIAS)
#ifndef PTE_ITERS
#define PTE_ITERS   8
#endif
#define IDLE_LINES  96          // 6 KiB of the 8 KiB D$
#define IDLE_FUNCS  8
#define IDLE_DELAY  2000        // time ticks the reader waits after the sleeper is ready (it is in wfi by then)
#define FL_LINES    32
#define FL_ITERS    64          // increments of every word per round
#define UART_BASE   0x04000000  // reg-shift 2
#define BOOTROM     0x00000000
#define IO_WORDS    64          // bootrom words compared
#define IO_ITERS    512         // reads per hart per round
#define SH_LINES    16          // lines owned by each hart in the share phase
#ifndef SH_ITERS
#define SH_ITERS    256         // owner updates of every line per round
#endif
#ifndef SH_LOCKS
#define SH_LOCKS    256         // lock acquisitions per hart per round and structure
#endif
#ifndef SMP_ROUNDS              // the whole test, repeated (board: make smp-smode-bin)
#define SMP_ROUNDS  1
#endif
#ifndef SMP_PRINT               // progress line every SMP_PRINT rounds
#define SMP_PRINT   1
#endif

// in .data (part of the .bin, loaded as 0): in .bss it would hold stale memory on the board and the boot hart
// would skip clearing the bss. Set by the boot hart, then the secondary harts do not clear the bss
__attribute__((section(".data"))) volatile int boot_done = 0;

static volatile int      hart_up[NUM_HARTS];
static volatile uint32_t timer_irqs[NUM_HARTS];
static volatile uint32_t ipi_irqs[NUM_HARTS];
static volatile uint32_t other_traps[NUM_HARTS];
static volatile int      periodic[NUM_HARTS];
static volatile uint32_t amo_counter;
static volatile uint32_t lrsc_counter;
static volatile uint32_t recover_pc[NUM_HARTS];  // exception: resume there (0: skip the instruction)
static volatile uint32_t exc_cause[NUM_HARTS];
static volatile uint32_t exc_tval[NUM_HARTS];
static uint32_t          pt_root[1024] __attribute__((aligned(4096)));
static uint32_t          code_buf[16] __attribute__((aligned(64)));
static volatile int      pt_go, pt_ack, code_go, code_ack;
static volatile uint32_t pt_fail, code_fail, mis_fail[NUM_HARTS];
static volatile uint32_t pt_info[2], code_info[2], mis_info[NUM_HARTS][3];
static uint32_t          mm_template[1024] __attribute__((aligned(4096)));
static volatile uint32_t mm_root[NUM_HARTS];          // root page table of each hart, published by its builder
static volatile uint32_t mm_fail[NUM_HARTS], mm_loads[NUM_HARTS], mm_info[NUM_HARTS][5];
static volatile uint32_t pte_map[PTE_PAGES];          // pa behind each page, 0: unmapped
static volatile uint32_t pte_fail[NUM_HARTS], pte_info[NUM_HARTS][6];
static volatile uint32_t pte_afault[NUM_HARTS], pte_spurious[NUM_HARTS], pte_unmapped[NUM_HARTS];
static volatile uint32_t pte_unmapped_exp[NUM_HARTS], pte_stuck[NUM_HARTS], pte_last_tval[NUM_HARTS], pte_same[NUM_HARTS];
static volatile uint32_t pte_checks[NUM_HARTS];
static volatile uint32_t u_ret[NUM_HARTS];             // S mode resume address after the ecall of U mode
static uint32_t          u_in[NUM_HARTS][PTE_PAGES * 3], u_out[NUM_HARTS][PTE_PAGES * 2];
#define PTE_L2 ((volatile uint32_t *)(PTE_ROOT_PA + 0x1000))
static uint32_t          idle_data[IDLE_LINES][16] __attribute__((aligned(64)));
static uint32_t          idle_code[IDLE_FUNCS][16] __attribute__((aligned(64)));
static volatile uint32_t idle_ready, idle_ipis[NUM_HARTS], idle_fail, idle_info[5];
static volatile uint32_t fl_data[FL_LINES][16] __attribute__((aligned(64)));
static volatile uint32_t fl_fail[NUM_HARTS], fl_info[NUM_HARTS][4], fl_fences[NUM_HARTS];
static uint32_t          io_ref[IO_WORDS + 2];      // bootrom words, then UART LCR and IER: read alone by hart 0
static volatile uint32_t io_fail[NUM_HARTS], io_info[NUM_HARTS][4], io_reads[NUM_HARTS];
// share phase: sh_data[h] owned (written) by hart h, read by the other one
static volatile uint32_t sh_data[NUM_HARTS][SH_LINES][16] __attribute__((aligned(64)));
struct sh_struct {              // a runqueue: ticket lock, then fields written under it
    volatile uint32_t lock;     // ticket lock: [15:0] owner, [31:16] next
    volatile uint32_t owner, count, f[13];
};
static struct sh_struct  sh_in __attribute__((aligned(64)));                 // lock in the line of the fields
static volatile uint32_t sh_lock_out __attribute__((aligned(64)));           // lock of sh_out, its own line
static struct sh_struct  sh_out __attribute__((aligned(64)));
static volatile uint32_t sh_fail[NUM_HARTS], sh_info[NUM_HARTS][5], sh_rd_fail[NUM_HARTS], sh_rd_info[NUM_HARTS][4];
static volatile uint32_t sh_lock_fail[NUM_HARTS], sh_lock_info[NUM_HARTS][4];
static volatile int      barrier_count;
static volatile uint32_t stop_all;

extern void _start(void);
extern void u_check(uint32_t *in, uint32_t *out, uint32_t n);
extern void u_ecall(void);

// -----------------
// SBI
// -----------------
struct sbiret { long error; long value; };

static struct sbiret sbi_call(long ext, long fid, long a0, long a1, long a2, long a3)
{
    register long r_a0 asm("a0") = a0;
    register long r_a1 asm("a1") = a1;
    register long r_a2 asm("a2") = a2;
    register long r_a3 asm("a3") = a3;
    register long r_a6 asm("a6") = fid;
    register long r_a7 asm("a7") = ext;
    asm volatile("ecall" : "+r"(r_a0), "+r"(r_a1) : "r"(r_a2), "r"(r_a3), "r"(r_a6), "r"(r_a7) : "memory");
    return (struct sbiret){ r_a0, r_a1 };
}

#define SBI_EXT_TIME   0x54494D45
#define SBI_EXT_IPI    0x735049
#define SBI_EXT_RFENCE 0x52464E43
#define SBI_EXT_HSM    0x48534D

static void putc_(char c) { sbi_call(0x01, 0, c, 0, 0, 0); }  // legacy console_putchar
static void puts_(const char *s) { while (*s) putc_(*s++); }
static void puthex(uint32_t v)
{
    puts_("0x");
    for (int i = 28; i >= 0; i -= 4) putc_("0123456789ABCDEF"[(v >> i) & 0xf]);
}

static uint64_t rdtime(void)
{
    uint32_t hi, lo, hi2;
    do {
        asm volatile("rdtimeh %0" : "=r"(hi));
        asm volatile("rdtime %0" : "=r"(lo));
        asm volatile("rdtimeh %0" : "=r"(hi2));
    } while (hi != hi2);
    return ((uint64_t)hi << 32) | lo;
}

static void set_timer(uint64_t t) { sbi_call(SBI_EXT_TIME, 0, (long)(uint32_t)t, (long)(t >> 32), 0, 0); }
static void send_ipi(unsigned long mask) { sbi_call(SBI_EXT_IPI, 0, mask, 0, 0, 0); }

static int hartid(void)
{
    int h;
    asm volatile("mv %0, tp" : "=r"(h));
    return h;
}

// -----------------
// S mode trap handler
// -----------------
__attribute__((interrupt("supervisor"), aligned(4))) static void s_trap(void)
{
    uint32_t cause;
    int h = hartid();
    asm volatile("csrr %0, scause" : "=r"(cause));
    if (cause == 0x80000005) {          // supervisor timer
        timer_irqs[h]++;
        set_timer(periodic[h] ? rdtime() + TICK : ~0ULL);
    } else if (cause == 0x80000001) {   // supervisor software (SBI IPI)
        asm volatile("csrc sip, %0" :: "r"(1 << 1));
        ipi_irqs[h]++;
    } else if (cause == 8) {            // ecall from U mode: back to S mode after the sret of u_enter
        asm volatile("csrw sepc, %0\n csrs sstatus, %1" :: "r"(u_ret[h]), "r"(1 << 8));
    } else {
        uint32_t epc, tval;
        asm volatile("csrr %0, stval" : "=r"(tval));
        if ((cause == 13 || cause == 15) && tval - PTE_VA < PTE_PAGES * 4096) {
            // a pte page, as handle_pte_fault: A/D missing -> set them, retry. Present with A/D: spurious (a stale
            // entry, legal), flush and retry. Not present: skip the access (expected for the unmapped pages)
            volatile uint32_t *pte = &PTE_L2[(tval - PTE_VA) >> 12];
            uint32_t v = *pte, need = 0x40 | (cause == 15 ? 0x80 : 0);
            pte_same[h] = tval == pte_last_tval[h] ? pte_same[h] + 1 : 0;
            pte_last_tval[h] = tval;
            if ((v & 1) && pte_same[h] < 100) {
                if ((v & need) != need) { __atomic_fetch_or(pte, need, __ATOMIC_RELAXED); pte_afault[h]++; }
                else pte_spurious[h]++;
                asm volatile("sfence.vma %0, zero" :: "r"(tval) : "memory");
                return;
            }
            if (v & 1) pte_stuck[h]++;
            else pte_unmapped[h]++;
            pte_same[h] = 0;
            asm volatile("csrr %0, sepc" : "=r"(epc));
            asm volatile("csrw sepc, %0" :: "r"(epc + 4));
            return;
        }
        other_traps[h]++;
        exc_cause[h] = cause;
        exc_tval[h] = tval;
        if (other_traps[h] == 1000) {   // trap storm: print it once
            asm volatile("csrr %0, sepc" : "=r"(epc));
            puts_("TRAP STORM hart "); putc_('0' + h); puts_(" cause "); puthex(cause);
            puts_(" sepc "); puthex(epc); puts_(" stval "); puthex(tval); puts_(" recover "); puthex(recover_pc[h]);
            putc_('\n');
        }
        asm volatile("csrr %0, sepc" : "=r"(epc));
        if (!(cause & 0x80000000)) asm volatile("csrw sepc, %0" :: "r"(recover_pc[h] ? recover_pc[h] : epc + 4));
    }
}

static void irq_on(void)
{
    asm volatile("csrw stvec, %0" :: "r"(s_trap));
    asm volatile("csrs sie, %0" :: "r"((1 << 5) | (1 << 1)));  // STIE, SSIE
    asm volatile("csrs sstatus, %0" :: "r"(1 << 1));            // SIE
}

// the Linux idle pattern: wfi with SIE off (it wakes on a pending enabled interrupt), then SIE on takes it.
// Checking with SIE on would lose an interrupt taken between the check and the wfi
static void wfi_until(volatile uint32_t *v, uint32_t value)
{
    for (;;) {
        asm volatile("csrc sstatus, %0" :: "r"(1 << 1) : "memory");
        if (*v >= value) break;
        asm volatile("wfi");
        asm volatile("csrs sstatus, %0" :: "r"(1 << 1) : "memory");
    }
    asm volatile("csrs sstatus, %0" :: "r"(1 << 1) : "memory");
}

// -----------------
// test body, every hart, one round
// -----------------
static void barrier(void)
{
    static int gen[NUM_HARTS];
    int h = hartid();
    int target = ++gen[h] * NUM_HARTS;
    __atomic_fetch_add(&barrier_count, 1, __ATOMIC_SEQ_CST);
    while (__atomic_load_n(&barrier_count, __ATOMIC_ACQUIRE) < target) ;
}

// mm: the checked words and their patterns
static uint32_t lin_off(int j) { return (j * 0x10044) & 0x3FFFFC; }
static uint32_t user_off(uint32_t p) { return (p * 68) & 0xFFC; }
static uint32_t user_page(int j, uint32_t n, int t) { return (j * 7 + n * 13 + t * 101) % MM_USER_PAGES; }
#define LIN_PAT(pa)  ((pa) ^ 0x5A5AC3C3)
#define USER_PAT(pa) ((pa) ^ 0xA5A53C3C)

// once, MMU off: the template (global kernel entries + identity code and pool) and the patterns
static void mm_init(void)
{
    mm_template[0x10400000 >> 22] = ((0x10400000 >> 12) << 10) | 0xEF;    // code, data, stacks: G A D X W R V
    mm_template[MM_POOL_PA >> 22] = ((MM_POOL_PA >> 12) << 10) | 0xE7;    // page table pool: G A D W R V
    for (int k = 0; k < MM_LIN_MP; k++) {
        uint32_t pa = MM_LIN_PA + k * 0x400000;
        mm_template[(MM_LIN_VA >> 22) + k] = ((pa >> 12) << 10) | 0xE7;
        for (int j = 0; j < MM_LIN; j++) *(volatile uint32_t *)(pa + lin_off(j)) = LIN_PAT(pa + lin_off(j));
    }
    for (uint32_t p = 0; p < MM_USER_PAGES; p++) {
        uint32_t pa = MM_USER_PA + p * 4096 + user_off(p);
        *(volatile uint32_t *)pa = USER_PAT(pa);
    }
    // pte: the shared root, its level 2 table (page j -> user page j, U A D W R V) and the user code alias
    volatile uint32_t *root = (volatile uint32_t *)PTE_ROOT_PA;
    for (int i = 0; i < 1024; i++) { root[i] = mm_template[i]; PTE_L2[i] = 0; }
    root[U_ALIAS >> 22] = ((0x10400000 >> 12) << 10) | 0xDF;                 // D A U X W R V
    root[PTE_VA >> 22] = ((PTE_ROOT_PA + 0x1000) >> 12) << 10 | 0x01;
    for (int j = 0; j < PTE_PAGES; j++) {
        uint32_t pa = MM_USER_PA + j * 4096;
        PTE_L2[j] = ((pa >> 12) << 10) | 0xD7;
        pte_map[j] = pa;
    }
}

// a fresh root for hart t, iteration n, in pool slot `slot` (the builder runs with Sv32 on, identity pool)
static uint32_t mm_build(uint32_t slot, int t, uint32_t n)
{
    volatile uint32_t *root = (volatile uint32_t *)(MM_POOL_PA + slot * 0x2000);
    volatile uint32_t *l2 = root + 1024;
    for (int i = 0; i < 1024; i++) root[i] = 0;                       // clear_page
    for (int i = 512; i < 1024; i++) root[i] = mm_template[i];        // pgd_alloc: the kernel half
    root[0x10400000 >> 22] = mm_template[0x10400000 >> 22];
    root[MM_POOL_PA >> 22] = mm_template[MM_POOL_PA >> 22];
    for (int i = 0; i < 1024; i++) l2[i] = 0;
    for (int j = 0; j < MM_USER; j++)
        l2[j] = (((MM_USER_PA + user_page(j, n, t) * 4096) >> 12) << 10) | 0xC7;
    root[MM_USER_VA >> 22] = (((uint32_t)l2 >> 12) << 10) | 0x01;     // pointer to the level 2 table
    return (uint32_t)root;
}

// a load that may fault: the trap handler skips it, the value stays 0xdead
static void mm_load(int h, uint32_t n, uint32_t va, uint32_t exp)
{
    uint32_t v;
    asm volatile("li %0, 0xdead\n lw %0, 0(%1)" : "=&r"(v) : "r"(va) : "memory");
    mm_loads[h]++;
    if (v != exp && !mm_fail[h]++) {
        mm_info[h][0] = n; mm_info[h][1] = va; mm_info[h][2] = exp; mm_info[h][3] = v;
        __asm__ volatile("csrr %0, satp" : "=r"(v));
        mm_info[h][4] = v;
    }
}

static void mm_check(int h, uint32_t n)
{
    for (int k = 0; k < MM_LIN_MP; k++)
        for (int j = 0; j < MM_LIN; j++)
            mm_load(h, n, MM_LIN_VA + k * 0x400000 + lin_off(j), LIN_PAT(MM_LIN_PA + k * 0x400000 + lin_off(j)));
    for (int j = 0; j < MM_USER; j++) {
        uint32_t p = user_page(j, n, h);
        mm_load(h, n, MM_USER_VA + j * 4096 + user_off(p), USER_PAT(MM_USER_PA + p * 4096 + user_off(p)));
    }
}

// pte: the writer hart changes PTE_CHG PTEs, then flush_tlb_page: local sfence.vma va + remote by SBI
static void pte_update(int h, uint32_t n)
{
    static const uint32_t flags[3] = { 0xD7, 0x17, 0x57 };   // U W R V + A D, none, A
    for (int k = 0; k < PTE_CHG; k++) {
        uint32_t j = (n * 7 + k * 11) % PTE_PAGES, v = (n + k) % 4;
        uint32_t pa = MM_USER_PA + ((n * 13 + k * 29 + 3) % MM_USER_PAGES) * 4096;
        uint32_t va = PTE_VA + j * 4096;
        PTE_L2[j] = v == 3 ? 0 : ((pa >> 12) << 10) | flags[v];
        pte_map[j] = v == 3 ? 0 : pa;
        asm volatile("sfence.vma %0, zero" :: "r"(va) : "memory");
        sbi_call(SBI_EXT_RFENCE, 1, 1 << (h ^ 1), 0, va, 4096);    // remote_sfence_vma of one page
    }
}

// U mode: sret to the user alias of u_check, ra = u_ecall; the ecall comes back at 1:. SIE off from the sepc write
// to the sret (an interrupt in between would overwrite sepc and SPP), SPIE: on again in U mode and after the ecall
static void u_enter(int h, uint32_t *in, uint32_t *out, uint32_t cnt)
{
    register uint32_t a0 asm("a0") = UA(in), a1 asm("a1") = UA(out), a2 asm("a2") = cnt;
    asm volatile("csrci sstatus, 2\n la t0, 1f\n sw t0, 0(%[ret])\n csrw sepc, %[entry]\n"
                 "li t0, 0x100\n csrc sstatus, t0\n li t0, 0x20\n csrs sstatus, t0\n"   // SPP = U, SPIE
                 "mv ra, %[stub]\n sret\n 1:"
                 : "+r"(a0), "+r"(a1), "+r"(a2)
                 : [ret] "r"(&u_ret[h]), [entry] "r"(UA(u_check)), [stub] "r"(UA(u_ecall))
                 : "t0", "t1", "t2", "t3", "ra", "memory");
}

static void pte_check(int h, uint32_t n, int umode)
{
    for (int j = 0; j < PTE_PAGES; j++) {
        uint32_t pa = pte_map[j], p = pa ? (pa - MM_USER_PA) >> 12 : j;
        u_in[h][3 * j + 0] = PTE_VA + j * 4096 + user_off(p);
        u_in[h][3 * j + 1] = PTE_VA + j * 4096 + ((user_off(p) ^ 0x800) & 0xFF8) + 4 * h;
        u_in[h][3 * j + 2] = n ^ (j << 16) ^ (h << 31);
        if (!pa) pte_unmapped_exp[h] += 3;
    }
    if (umode) u_enter(h, u_in[h], u_out[h], PTE_PAGES);
    else u_check(u_in[h], u_out[h], PTE_PAGES);
    for (int j = 0; j < PTE_PAGES; j++) {
        uint32_t pa = pte_map[j], p = (pa - MM_USER_PA) >> 12;
        uint32_t e0 = pa ? USER_PAT(pa + user_off(p)) : 0xdead, e1 = pa ? u_in[h][3 * j + 2] : 0xdead;
        uint32_t g0 = u_out[h][2 * j], g1 = u_out[h][2 * j + 1];
        pte_checks[h]++;
        if ((g0 != e0 || g1 != e1) && !pte_fail[h]++) {
            pte_info[h][0] = n; pte_info[h][1] = PTE_VA + j * 4096; pte_info[h][2] = (umode << 31) | (pa >> 12);
            pte_info[h][3] = g0 != e0 ? e0 : e1; pte_info[h][4] = g0 != e0 ? g0 : g1; pte_info[h][5] = g0 != e0;
        }
    }
}

// idle: the expected word, as written by the sleeper (w0) or overwritten by the reader (w1)
static uint32_t idle_w0(uint32_t round, int l, int w) { return 0x1D1E0000 ^ (round << 16) ^ (l << 4) ^ w; }
static uint32_t idle_w1(uint32_t round, int l, int w) { return ~idle_w0(round, l, w); }

static void idle_err(int who, uint32_t round, int l, int w, uint32_t exp, uint32_t got)
{
    if (!idle_fail++) {
        idle_info[0] = (who << 31) | round; idle_info[1] = l < 0 ? (uint32_t)idle_code[w] : (uint32_t)&idle_data[l][w];
        idle_info[2] = exp; idle_info[3] = got; idle_info[4] = l * 16 + w;
    }
}

static void idle(int h, uint32_t round)
{
    int sleeper = round & 1;
    if (h == sleeper) {
        for (int l = 0; l < IDLE_LINES; l++)
            for (int w = 0; w < 16; w++) idle_data[l][w] = idle_w0(round, l, w);
        for (int f = 0; f < IDLE_FUNCS; f++) {
            idle_code[f][0] = (((round * 8 + f) & 0x7FF) << 20) | (10 << 7) | 0x13;   // addi a0, zero, imm
            idle_code[f][1] = 0x00008067;                                           // ret
        }
        uint32_t base = ipi_irqs[h];
        __atomic_store_n(&idle_ready, round, __ATOMIC_RELEASE);
        wfi_until(&ipi_irqs[h], base + 1);
        idle_ipis[h]++;
        for (int l = 0; l < IDLE_LINES; l++)                                       // the reader's overwrites
            for (int w = 0; w < 16; w++) {
                uint32_t exp = l % 3 == 0 ? idle_w1(round, l, w) : idle_w0(round, l, w), got = idle_data[l][w];
                if (got != exp) idle_err(1, round, l, w, exp, got);
            }
    } else {
        while (__atomic_load_n(&idle_ready, __ATOMIC_ACQUIRE) != round) ;
        uint64_t t = rdtime() + IDLE_DELAY;
        while (rdtime() < t) ;
        for (int l = 0; l < IDLE_LINES; l++)
            for (int w = 0; w < 16; w++) {
                uint32_t got = idle_data[l][w];
                if (got != idle_w0(round, l, w)) idle_err(0, round, l, w, idle_w0(round, l, w), got);
            }
        asm volatile("fence.i" ::: "memory");
        for (int f = 0; f < IDLE_FUNCS; f++) {
            uint32_t v, exp = (round * 8 + f) & 0x7FF;
            asm volatile("la t0, 1f\n sw t0, 0(%1)\n li a0, 0xdead\n jalr %2\n 1: mv %0, a0\n sw zero, 0(%1)"
                         : "=r"(v) : "r"(&recover_pc[h]), "r"(idle_code[f]) : "t0", "a0", "ra", "memory");
            if (v != exp) idle_err(0, round, -1, f, exp, v);
        }
        for (int l = 0; l < IDLE_LINES; l += 3)
            for (int w = 0; w < 16; w++) idle_data[l][w] = idle_w1(round, l, w);
        send_ipi(1 << sleeper);
    }
}

// flush: word (l, w) belongs to hart (l + w) & 1. Hart 0 runs fence.i every 3 iterations, hart 1 every 5
static void flush(int h, uint32_t round)
{
    for (uint32_t i = 0; i < FL_ITERS; i++) {
        uint32_t exp = (round - 1) * FL_ITERS + i;
        for (int l = 0; l < FL_LINES; l++)
            for (int w = (l + h) & 1; w < 16; w += 2) {
                uint32_t v = fl_data[l][w];
                if (v != exp && !fl_fail[h]++) {
                    fl_info[h][0] = (round << 16) | i; fl_info[h][1] = (uint32_t)&fl_data[l][w];
                    fl_info[h][2] = exp; fl_info[h][3] = v;
                }
                fl_data[l][w] = exp + 1;
            }
        if (i % (h ? 5 : 3) == 0) { asm volatile("fence.i" ::: "memory"); fl_fences[h]++; }
    }
}

// share: owner updates + remote reads, then the ticket locks
static void sh_err(int h, uint32_t what, volatile void *a, uint32_t exp, uint32_t got)
{
    if (!sh_fail[h]++) { sh_info[h][0] = what; sh_info[h][1] = (uint32_t)a; sh_info[h][2] = exp; sh_info[h][3] = got; }
}

static void tlock(volatile uint32_t *l)
{
    uint32_t t;
    asm volatile("amoadd.w.aqrl %0, %1, (%2)" : "=r"(t) : "r"(1 << 16), "r"(l) : "memory");
    uint32_t ticket = t >> 16;
    while (((volatile uint16_t *)l)[0] != (uint16_t)ticket) ;
    asm volatile("fence r, rw" ::: "memory");
}

static void tunlock(volatile uint32_t *l)
{
    uint16_t o = ((volatile uint16_t *)l)[0];
    asm volatile("fence rw, w" ::: "memory");
    ((volatile uint16_t *)l)[0] = o + 1;
}

static void sh_locked(int h, uint32_t round, struct sh_struct *s, volatile uint32_t *lock, uint32_t i, int which)
{
    tlock(lock);
    uint32_t c = s->count;
    s->owner = h + 1;
    for (int k = 0; k < 13; k++) s->f[k] = (h << 28) ^ (round << 12) ^ (i << 4) ^ k;
    ((volatile uint16_t *)&s->f[3])[1] = 0x5A00 | h;
    ((volatile uint8_t *)&s->f[5])[2] = 0xA0 | h;
    s->count = c + 1;
    uint32_t o = s->owner, c2 = s->count;
    if (o != (uint32_t)h + 1 || c2 != c + 1 || ((volatile uint16_t *)&s->f[3])[1] != (0x5A00 | h)) {
        if (!sh_lock_fail[h]++) {
            sh_lock_info[h][0] = (which << 31) | (round << 16) | i; sh_lock_info[h][1] = o;
            sh_lock_info[h][2] = c; sh_lock_info[h][3] = c2;
        }
    }
    s->owner = 0;
    tunlock(lock);
}

static void share(int h, uint32_t round)
{
    int o = h ^ 1;
    uint32_t base = (round - 1) * SH_ITERS;
    uint32_t last[SH_LINES];
    for (int l = 0; l < SH_LINES; l++) last[l] = base;
    for (uint32_t i = 1; i <= SH_ITERS; i++) {
        uint32_t seq = base + i;
        for (int l = 0; l < SH_LINES; l++) {
            volatile uint32_t *d = sh_data[h][l];
            // owner: words 0, 1, halfword of word 2, bytes of word 3, then read back
            d[0] = seq;
            d[1] = ~seq;
            ((volatile uint16_t *)&d[2])[1] = (uint16_t)seq;
            ((volatile uint8_t *)&d[3])[l & 3] = (uint8_t)seq;
            d[4 + (i & 7)] = seq ^ l;
            uint32_t r0 = d[0], r1 = d[1], r2 = ((volatile uint16_t *)&d[2])[1], r3 = ((volatile uint8_t *)&d[3])[l & 3];
            if (r0 != seq) sh_err(h, (i << 8) | (l << 2) | 0, &d[0], seq, r0);
            if (r1 != ~seq) sh_err(h, (i << 8) | (l << 2) | 1, &d[1], ~seq, r1);
            if (r2 != (uint16_t)seq) sh_err(h, (i << 8) | (l << 2) | 2, &d[2], (uint16_t)seq, r2);
            if (r3 != (uint8_t)seq) sh_err(h, (i << 8) | (l << 2) | 3, &d[3], (uint8_t)seq, r3);
            if (d[4 + (i & 7)] != (seq ^ l)) sh_err(h, (i << 8) | (l << 2) | 3, &d[4 + (i & 7)], seq ^ l, d[4 + (i & 7)]);
            // remote reader: the other hart's line l, word 0 only grows within the round
            volatile uint32_t *e = sh_data[o][l];
            uint32_t v = e[0];
            if (v < last[l] || v > base + SH_ITERS) {
                if (!sh_rd_fail[h]++) { sh_rd_info[h][0] = (round << 16) | i; sh_rd_info[h][1] = (uint32_t)&e[0];
                                        sh_rd_info[h][2] = last[l]; sh_rd_info[h][3] = v; }
            } else last[l] = v;
        }
    }
    barrier();
    // locks: both harts on both structures, the other hart reads the fields without lock in between
    for (uint32_t i = 0; i < SH_LOCKS; i++) {
        sh_locked(h, round, &sh_in, &sh_in.lock, i, 0);
        (void)sh_out.f[i % 13]; (void)sh_in.count;
        sh_locked(h, round, &sh_out, &sh_lock_out, i, 1);
        (void)sh_in.f[i % 13]; (void)sh_out.owner;
    }
}

static void io_init(void)
{
    for (int i = 0; i < IO_WORDS; i++) io_ref[i] = *(volatile uint32_t *)(BOOTROM + 4 * i);
    io_ref[IO_WORDS] = *(volatile uint32_t *)(UART_BASE + 3 * 4);       // LCR
    io_ref[IO_WORDS + 1] = *(volatile uint32_t *)(UART_BASE + 1 * 4);   // IER
}

// io: hart 0 reads LCR, a bootrom word, IER; hart 1 a bootrom word, IER, two bootrom words, LCR
static void io(int h, uint32_t round)
{
    for (uint32_t i = 0; i < IO_ITERS; i++) {
        uint32_t k = (i * 7 + h * 13 + round) % (IO_WORDS + 2), addr;
        if (h == 0) k = (i % 3 == 0) ? IO_WORDS : (i % 3 == 1) ? k % IO_WORDS : IO_WORDS + 1;
        else        k = (i % 5 == 1) ? IO_WORDS + 1 : (i % 5 == 4) ? IO_WORDS : k % IO_WORDS;
        addr = k < IO_WORDS ? BOOTROM + 4 * k : UART_BASE + (k == IO_WORDS ? 3 : 1) * 4;
        uint32_t v = *(volatile uint32_t *)addr;
        io_reads[h]++;
        if (v != io_ref[k] && !io_fail[h]++) {
            io_info[h][0] = (round << 16) | i; io_info[h][1] = addr; io_info[h][2] = io_ref[k]; io_info[h][3] = v;
        }
    }
}

static void test(int h, uint32_t round)
{
    // timer interrupts one by one, in wfi
    uint32_t base = timer_irqs[h];
    for (uint32_t i = 1; i <= TIMER_ROUNDS; i++) {
        set_timer(rdtime() + TICK);
        wfi_until(&timer_irqs[h], base + i);
    }
    base = ipi_irqs[h];
    barrier();

    // IPI ping-pong: hart 0 sends to hart 1, hart 1 answers
    for (uint32_t i = 1; i <= IPI_ROUNDS; i++) {
        if (h == 0) {
            send_ipi(1 << 1);
            wfi_until(&ipi_irqs[0], base + i);
        } else if (h == 1) {
            wfi_until(&ipi_irqs[1], base + i);
            send_ipi(1 << 0);
        }
    }
    barrier();

    // shared counters under a periodic timer
    periodic[h] = 1;
    set_timer(rdtime() + TICK);
    for (int i = 0; i < AMO_ITERS; i++) __atomic_fetch_add(&amo_counter, 1, __ATOMIC_RELAXED);
    for (int i = 0; i < LRSC_ITERS; i++) {
        uint32_t tmp, fail;
        asm volatile("1: lr.w %0, (%2)\n addi %0, %0, 1\n sc.w %1, %0, (%2)\n bnez %1, 1b"
                     : "=&r"(tmp), "=&r"(fail) : "r"(&lrsc_counter) : "memory");
    }
    periodic[h] = 0;
    set_timer(~0ULL);

    // remote fences on all harts
    sbi_call(SBI_EXT_RFENCE, 1, (1 << NUM_HARTS) - 1, 0, 0, -1);   // remote_sfence_vma, all
    sbi_call(SBI_EXT_RFENCE, 0, (1 << NUM_HARTS) - 1, 0, 0, 0);    // remote_fence_i
    barrier();

    // page tables: hart 0 writes them (dirty in its D$, no flush), hart 1 switches satp and loads through them
    for (uint32_t r = 1; r <= PT_ROUNDS; r++) {
        int n = (round - 1) * PT_ROUNDS + r;
        uint32_t exp = 0xA0000000 | (round << 8) | r;
        if (h == 0) {
            uint32_t pa = PT_DATA + (r - 1) * 0x400000;
            *(volatile uint32_t *)pa = exp;
            for (int i = 0; i < 1024; i++) pt_root[i] = 0;
            // megapages: identity 0x1040_0000 (code, data, stacks) RWX, VA 0x4000_0000 -> pa RW. V R W X A D = 0xCF
            pt_root[0x10400000 >> 22] = ((0x10400000 >> 12) << 10) | 0xCF;
            pt_root[0x40000000 >> 22] = ((pa >> 12) << 10) | 0xC7;
            __atomic_store_n(&pt_go, n, __ATOMIC_RELEASE);
            while (__atomic_load_n(&pt_ack, __ATOMIC_ACQUIRE) != n) ;
        } else if (h == 1) {
            while (__atomic_load_n(&pt_go, __ATOMIC_ACQUIRE) != n) ;
            uint32_t v;
            asm volatile("csrw satp, %1\n sfence.vma\n li %0, 0xdead\n lw %0, 0(%2)\n csrw satp, zero\n sfence.vma"
                         : "=&r"(v) : "r"(0x80000000 | ((uint32_t)pt_root >> 12)), "r"(0x40000000) : "memory");
            if (v != exp && !pt_fail++) { pt_info[0] = exp; pt_info[1] = v; }
            __atomic_store_n(&pt_ack, n, __ATOMIC_RELEASE);
        }
    }

    // code: hart 0 writes a function returning a new value, remote fence.i, hart 1 calls it
    for (uint32_t r = 1; r <= CODE_ROUNDS; r++) {
        int n = (round - 1) * CODE_ROUNDS + r;
        uint32_t exp = 1 + n % 2000;
        if (h == 0) {
            code_buf[0] = (exp << 20) | (10 << 7) | 0x13;           // addi a0, zero, exp
            code_buf[1] = 0x00008067;                               // ret
            sbi_call(SBI_EXT_RFENCE, 0, (1 << NUM_HARTS) - 1, 0, 0, 0);   // remote_fence_i, as flush_icache_all
            __atomic_store_n(&code_go, n, __ATOMIC_RELEASE);
            while (__atomic_load_n(&code_ack, __ATOMIC_ACQUIRE) != n) ;
        } else if (h == 1) {
            while (__atomic_load_n(&code_go, __ATOMIC_ACQUIRE) != n) ;
            uint32_t v;
            asm volatile("la t0, 1f\n sw t0, 0(%1)\n li a0, 0xdead\n jalr %2\n 1: mv %0, a0\n sw zero, 0(%1)"
                         : "=r"(v) : "r"(&recover_pc[h]), "r"(code_buf) : "t0", "a0", "ra", "memory");
            if (v != exp && !code_fail++) { code_info[0] = exp; code_info[1] = v; }
            __atomic_store_n(&code_ack, n, __ATOMIC_RELEASE);
        }
    }
    barrier();

    // misaligned accesses through the MMU (the last page table of the pt test, VA 0x4000_0000 mapped), all harts:
    // each one traps to OpenSBI, which emulates it with MPRV byte accesses and an MPRV read of the instruction
    asm volatile("csrw satp, %0\n sfence.vma" :: "r"(0x80000000 | ((uint32_t)pt_root >> 12)) : "memory");
    for (uint32_t i = 0; i < MIS_ITERS; i++) {
        uint32_t off = 0x1000 * h + 8 * i + 1 + (i % 3);           // 1..3 bytes off a word, 8 B apart
        volatile uint32_t *p = (volatile uint32_t *)(0x40000000 + off);
        uint32_t v = 0xC0DE0000 ^ (h << 12) ^ (round << 6) ^ i, got;
        *p = v;                                                     // misaligned store
        got = *p;                                                   // misaligned load
        if (got != v && !mis_fail[h]++) { mis_info[h][0] = off; mis_info[h][1] = v; mis_info[h][2] = got; }
    }
    asm volatile("csrw satp, zero\n sfence.vma" ::: "memory");
    barrier();

    // mm: a fresh root every iteration, under a periodic timer. The slots of an iteration differ from the ones
    // of the previous iteration (still in use until the switch), and over the rounds every slot goes to both harts
    periodic[h] = 1;
    set_timer(rdtime() + TICK);
    for (uint32_t i = 0; i < MM_ITERS; i++) {
        uint32_t n = (round - 1) * MM_ITERS + i;
        int t = (n & 1) ? h ^ 1 : h;                                // odd: build the root of the other hart
        mm_root[t] = mm_build((n * 3 + t) % MM_POOL, t, n);
        barrier();
        asm volatile("csrw satp, %0\n sfence.vma" :: "r"(0x80000000 | (mm_root[h] >> 12)) : "memory");  // switch_mm
        mm_check(h, n);
    }
    asm volatile("csrw satp, zero\n sfence.vma" ::: "memory");

    // pte: one address space, PTE changes by one hart with single page flushes, checks in U mode or S mode + SUM
    asm volatile("csrw satp, %0\n sfence.vma\n csrs sstatus, %1"
                 :: "r"(0x80000000 | (PTE_ROOT_PA >> 12)), "r"(1 << 18) : "memory");
    for (uint32_t i = 0; i < PTE_ITERS; i++) {
        uint32_t n = (round - 1) * PTE_ITERS + i;
        barrier();
        if (h == (int)(n & 1)) pte_update(h, n);
        barrier();
        pte_check(h, n, (n + h) & 1);
    }
    asm volatile("csrc sstatus, %0\n csrw satp, zero\n sfence.vma" :: "r"(1 << 18) : "memory");
    periodic[h] = 0;
    set_timer(~0ULL);
    barrier();

    idle(h, round);
    barrier();

    flush(h, round);
    barrier();

    io(h, round);
    barrier();

    share(h, round);
    barrier();
}

static uint32_t report(uint32_t rounds, int final)
{
    uint32_t fail = 0;
    for (int o = 0; o < NUM_HARTS; o++) {
        if (timer_irqs[o] < TIMER_ROUNDS * rounds) fail |= 1 << (4 * o);
        if (ipi_irqs[o] != IPI_ROUNDS * rounds + idle_ipis[o]) fail |= 2 << (4 * o);
        if (other_traps[o]) fail |= 4 << (4 * o);
        if (mis_fail[o]) fail |= 1 << 20;
        if (mm_fail[o] || mm_loads[o] != MM_ITERS * (MM_LIN_MP * MM_LIN + MM_USER) * rounds) fail |= 1 << (21 + o);
        if (pte_fail[o] || pte_stuck[o] || pte_unmapped[o] != pte_unmapped_exp[o] ||
            pte_checks[o] != PTE_ITERS * PTE_PAGES * rounds) fail |= 1 << (24 + o);
    }
    if (amo_counter != NUM_HARTS * AMO_ITERS * rounds) fail |= 1 << 16;
    if (lrsc_counter != NUM_HARTS * LRSC_ITERS * rounds) fail |= 1 << 17;
    if (pt_fail) fail |= 1 << 18;
    if (code_fail) fail |= 1 << 19;
    if (idle_fail || idle_ipis[0] + idle_ipis[1] != rounds) fail |= 1 << 26;
    if (fl_fail[0] || fl_fail[1]) fail |= 1 << 27;
    if (io_fail[0] || io_fail[1] || io_reads[0] + io_reads[1] != NUM_HARTS * IO_ITERS * rounds) fail |= 1 << 28;
    if (sh_fail[0] || sh_fail[1] || sh_rd_fail[0] || sh_rd_fail[1] || sh_lock_fail[0] || sh_lock_fail[1] ||
        sh_in.count != NUM_HARTS * SH_LOCKS * rounds || sh_out.count != NUM_HARTS * SH_LOCKS * rounds) fail |= 1 << 29;
    if (!fail && !final) {
        puts_("round "); puthex(rounds); puts_(" ok\n");
        return 0;
    }
    puts_("round "); puthex(rounds); puts_(" fail "); puthex(fail); putc_('\n');
    for (int o = 0; o < NUM_HARTS; o++) {
        puts_("hart "); putc_('0' + o);
        puts_(" timer "); puthex(timer_irqs[o]);
        puts_(" ipi "); puthex(ipi_irqs[o]);
        puts_(" traps "); puthex(other_traps[o]);
        puts_(" last cause "); puthex(exc_cause[o]);
        puts_(" tval "); puthex(exc_tval[o]);
        puts_(" mm loads "); puthex(mm_loads[o]);
        putc_('\n');
        puts_("pte hart "); putc_('0' + o);
        puts_(" checks "); puthex(pte_checks[o]); puts_(" ad faults "); puthex(pte_afault[o]);
        puts_(" spurious "); puthex(pte_spurious[o]); puts_(" unmapped faults "); puthex(pte_unmapped[o]);
        puts_(" expected "); puthex(pte_unmapped_exp[o]); puts_(" stuck "); puthex(pte_stuck[o]); putc_('\n');
        if (pte_fail[o]) {
            puts_("pte hart "); putc_('0' + o); puts_(" fails "); puthex(pte_fail[o]);
            puts_(" iter "); puthex(pte_info[o][0]); puts_(" va "); puthex(pte_info[o][1]);
            puts_(" umode|ppn "); puthex(pte_info[o][2]); puts_(pte_info[o][5] ? " load" : " store readback");
            puts_(" expected "); puthex(pte_info[o][3]); puts_(" read "); puthex(pte_info[o][4]); putc_('\n');
        }
        if (mm_fail[o]) {
            puts_("mm hart "); putc_('0' + o); puts_(" fails "); puthex(mm_fail[o]);
            puts_(" iter "); puthex(mm_info[o][0]); puts_(" va "); puthex(mm_info[o][1]);
            puts_(" expected "); puthex(mm_info[o][2]); puts_(" read "); puthex(mm_info[o][3]);
            puts_(" satp "); puthex(mm_info[o][4]); putc_('\n');
        }
        if (mis_fail[o]) {
            puts_("misaligned hart "); putc_('0' + o); puts_(" fails "); puthex(mis_fail[o]);
            puts_(" off "); puthex(mis_info[o][0]); puts_(" wrote "); puthex(mis_info[o][1]);
            puts_(" read "); puthex(mis_info[o][2]); putc_('\n');
        }
    }
    if (pt_fail) { puts_("pt fails "); puthex(pt_fail); puts_(" expected "); puthex(pt_info[0]); puts_(" read "); puthex(pt_info[1]); putc_('\n'); }
    if (code_fail) { puts_("code fails "); puthex(code_fail); puts_(" expected "); puthex(code_info[0]); puts_(" returned "); puthex(code_info[1]); putc_('\n'); }
    puts_("idle sleeps "); puthex(idle_ipis[0]); puts_(" "); puthex(idle_ipis[1]); puts_(" fails "); puthex(idle_fail);
    if (idle_fail) {
        puts_(idle_info[0] >> 31 ? " woken hart" : " reader"); puts_(" round "); puthex(idle_info[0] & 0x7FFFFFFF);
        puts_(" addr "); puthex(idle_info[1]); puts_(" word "); puthex(idle_info[4]);
        puts_(" expected "); puthex(idle_info[2]); puts_(" read "); puthex(idle_info[3]);
    }
    putc_('\n');
    for (int o = 0; o < NUM_HARTS; o++) {
        puts_("flush hart "); putc_('0' + o); puts_(" fence.i "); puthex(fl_fences[o]); puts_(" fails "); puthex(fl_fail[o]);
        if (fl_fail[o]) {
            puts_(" round|iter "); puthex(fl_info[o][0]); puts_(" addr "); puthex(fl_info[o][1]);
            puts_(" expected "); puthex(fl_info[o][2]); puts_(" read "); puthex(fl_info[o][3]);
        }
        putc_('\n');
    }
    for (int o = 0; o < NUM_HARTS; o++) {
        puts_("io hart "); putc_('0' + o); puts_(" reads "); puthex(io_reads[o]); puts_(" fails "); puthex(io_fail[o]);
        if (io_fail[o]) {
            puts_(" round|iter "); puthex(io_info[o][0]); puts_(" addr "); puthex(io_info[o][1]);
            puts_(" expected "); puthex(io_info[o][2]); puts_(" read "); puthex(io_info[o][3]);
        }
        putc_('\n');
    }
    for (int o = 0; o < NUM_HARTS; o++) {
        puts_("share hart "); putc_('0' + o); puts_(" own fails "); puthex(sh_fail[o]);
        if (sh_fail[o]) { puts_(" iter|line|field "); puthex(sh_info[o][0]); puts_(" addr "); puthex(sh_info[o][1]);
                          puts_(" expected "); puthex(sh_info[o][2]); puts_(" read "); puthex(sh_info[o][3]); }
        puts_(" remote fails "); puthex(sh_rd_fail[o]);
        if (sh_rd_fail[o]) { puts_(" round|iter "); puthex(sh_rd_info[o][0]); puts_(" addr "); puthex(sh_rd_info[o][1]);
                             puts_(" last "); puthex(sh_rd_info[o][2]); puts_(" read "); puthex(sh_rd_info[o][3]); }
        puts_(" lock fails "); puthex(sh_lock_fail[o]);
        if (sh_lock_fail[o]) { puts_(" which|round|iter "); puthex(sh_lock_info[o][0]); puts_(" owner "); puthex(sh_lock_info[o][1]);
                               puts_(" count "); puthex(sh_lock_info[o][2]); puts_(" -> "); puthex(sh_lock_info[o][3]); }
        putc_('\n');
    }
    puts_("share locks "); puthex(sh_in.count); puts_(" "); puthex(sh_out.count); putc_('\n');
    puts_("amo "); puthex(amo_counter); puts_(" lrsc "); puthex(lrsc_counter); putc_('\n');
    return fail;
}

void smain(int h)
{
    asm volatile("mv tp, %0" :: "r"(h));
    irq_on();
    if (h == 0) {
        boot_done = 1;
        mm_init();
        io_init();
        puts_("SMP_SMODE start, rounds "); puthex(SMP_ROUNDS); putc_('\n');
        for (int o = 1; o < NUM_HARTS; o++) {
            struct sbiret r = sbi_call(SBI_EXT_HSM, 0, o, (long)_start, 0, 0);
            if (r.error) { puts_("SMP_SMODE_DONE FAIL hart_start "); puthex(r.error); putc_('\n'); return; }
        }
        for (int o = 1; o < NUM_HARTS; o++) while (!hart_up[o]) ;
        puts_("SMP_SMODE harts up\n");
    } else {
        hart_up[h] = 1;
    }
    for (uint32_t round = 1; round <= SMP_ROUNDS; round++) {
        test(h, round);
        if (h == 0 && (round == 1 || round % SMP_PRINT == 0 || round == SMP_ROUNDS)) stop_all = report(round, round == SMP_ROUNDS);
        barrier();
        if (stop_all) break;
    }
    if (h != 0) return;
    if (stop_all) { puts_("SMP_SMODE_DONE FAIL "); puthex(stop_all); putc_('\n'); }
    else puts_("SMP_SMODE_DONE PASS\n");
}
