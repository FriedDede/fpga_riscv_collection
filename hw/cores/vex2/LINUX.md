# VexiiRiscv Linux cluster (vex2_linux)

A coherent multi-hart VexiiRiscv cluster able to run Linux, with almost the whole 32 bit address
space (3.75 GiB) as DRAM on the HBM. It is a separate core of the repository: `make vex2_linux`,
`make sim-vex2_linux`.

| File | Content |
|------|---------|
| `hw/cores/vex2/GenVexiiRiscvU55Linux.scala` | the SpinalHDL generator of the coherent complex (`VexiiRiscvU55Linux`) |
| `hw/cluster/cd_wrappers/vex2_linux_cd_wrapper.sv` | the complex in its own clock domain, AXI CDCs to the cluster |
| `hw/cluster/tops/u55_vex2_linux_top.sv` | FPGA top `vex2_linux_u55_xilinx_bd` |
| `bootrom_u55` `CORE=vex2_linux` | bootrom: every hart jumps to 0x1001_0000 |
| `sim/vex2_linux` | xcelium testbench and smoke test payload |

## Architecture

```
 clk_core domain (one clock: coherent TileLink is not crossed)            clk_cluster            clk_periph
┌───────────────────── VexiiRiscvU55Linux ─────────────────────┐
│ hart 0..N-1: RV32IMA, M/S/U, Sv32 MMU, 8 KiB I$, 8 KiB D$     │
│   I$, D$ ──► coherent L2 (CacheFiber, Zicbom flushes) ──► mem_axi ═cdc═► cut ─► HBM S00
│   uncached ─┬─► CLINT 0x0200_0000 (time csr, mtip, msip)      │
│             ├─► PLIC  0x0C00_0000 (M and S context per hart)  │
│             └─► iobus_axi ════════════════════════════cdc════► io xbar ─┬─► bootrom
│ interrupts[7:0] (PLIC sources 1..8) ◄── sync ◄──────────────────────────┼─────────── UART, timer
└───────────────────────────────────────────────────────────────┘         └─cdc─► periph xbar ─► UART, timer
```

- The harts, the L2, the CLINT and the PLIC are generated together (`VexiiRiscvU55Linux`): a coherent
  TileLink bus cannot be crossed or built from the PULP AXI IPs. Its two AXI4 masters (64 bit, 8 bit ids,
  physical addresses) are the boundary with the SystemVerilog side.
- The L2 is mandatory: with coherent D$, `cbo.clean/flush/inval` are executed by the last level cache.
- `time` reads the CLINT `mtime`, which counts `clk_core` cycles (timebase = `FREQ_CORE`).
- The PULP CLINT and PLIC are not used: the PLIC of `infra/axi_pheripherals` has two contexts (one hart)
  and its register map (0xC00_0000) is not reachable through its 27 bit APB address.
- A single cluster: `CLUSTER_NUMBER` is gone from the top, the cluster owns all the DRAM.

## Address map

| Range                     | Target | Path |
|---------------------------|--------|------|
| 0x0000_0000 - 0x0000_FFFF | bootrom (executable) | iobus -> io xbar |
| 0x0200_0000 - 0x0200_FFFF | CLINT (SiFive layout) | inside the complex |
| 0x0400_0000 - 0x0400_0FFF | UART (16550, `reg-shift` 2) | iobus -> peripherals |
| 0x0400_1000 - 0x0400_1FFF | timer | iobus -> peripherals |
| 0x0C00_0000 - 0x0C3F_FFFF | PLIC (SiFive layout) | inside the complex |
| 0x1000_0000 - 0xFFFF_FFFF | DRAM, 3.75 GiB (main memory, executable, cacheable) | mem -> HBM S00 |

The whole DRAM is on HBM channel S00, whose block design address space covers HBM [0, 4 GiB)
(`qdma_interface.tcl`, `HBM_ASSIGN_CHANNEL_4G`), so **the HBM address of a byte is its physical address**: the host loads a payload at the HBM offset equal to its link address. The first
256 MiB of HBM are not reachable by the harts (free for the host). The PMA of the harts is derived from
this map by the generator (`U55LinuxMap`): keep the two in sync.

PLIC sources: 1 UART, 2..5 timer (2 timers, overflow and compare), 6..8 unused. Contexts: 2h = M mode
of hart h, 2h + 1 = S mode of hart h.

## Configuration

`VEX2_LINUX_ARGS` (Makefile, default `--cpu-count $(CPUS) --l2-bytes 65536 --l2-ways 4 --with-jtag --debug-triggers 2 --with-probes`):
- `--cpu-count <n>`: harts (`mhartid` 0..n-1), `make vex2_linux CPUS=<n>` (default 2). The top gets it as `NUM_HARTS`
  (create_project.tcl reads it from the generator arguments of the run). Several configurations side by side:
  `make vex2_linux CPUS=4 TAG=4c` builds in `build/vex2_linux-4c`, then `make bitgen CORE=vex2_linux TAG=4c`.
  Software: `HARTS=<n>` in sw/vex2_linux, `-c 'set VEX2_HARTS <n>'` for OpenOCD
- `--l2-bytes`, `--l2-ways`: L2 size and ways
- `--with-jtag`: RISC-V debug module (Debug Spec 1.0) shared by all the harts, required by
  `vex2_linux_cd_wrapper`. `--debug-triggers <n>`: hardware breakpoints per hart (see JTAG debug)
- `--with-probes`: per hart status outputs (commit, pc, wfi, trap, execute frozen, trap FSM busy/reason),
  required by `vex2_linux_cd_wrapper` (2 harts) for its stall watchdog and ILA
- any VexiiRiscv `ParamSimple` option over the .scala configuration (e.g. the dual issue options of
  [DSE.md](DSE.md)); the L1 caches can grow in ways only (the MMU allows at most 64 sets, 4 KiB per way)

The .scala configuration: RV32IMA + Zicsr, Zifencei, Zicntr, Zicbom, S and U modes, Sv32, single issue,
BTB + GShare + RAS, 2 way 8 KiB I$ and D$ with 64 byte lines, 64 KiB 4 way L2, no FPU, no PMP.

The generator zero-initializes the memories and the registers without reset (Verilog initial values,
the FPGA power-up state): the LR/SC reservation age counter of VexiiRiscv has no reset, and an X there
keeps a hart that never accessed io from ever getting a reservation in RTL simulation.

## Boot

`bootrom_vex2_linux` sends every hart to 0x1001_0000 with `a0 = mhartid`, `a1 = 0`, without stack.
The payload there picks the boot hart, as OpenSBI does. For Linux (not done yet):
- OpenSBI `PLATFORM=generic`, `PLATFORM_RISCV_ISA=rv32ima_zicsr_zifencei`, `FW_TEXT_START=0x10010000`,
  `FW_JUMP_ADDR` = kernel (4 MiB aligned, e.g. 0x1040_0000), device tree built in (`FW_FDT_PATH`)
- device tree: `riscv,isa = "rv32ima_zicsr_zifencei_zicbom"`, `mmu-type = "riscv,sv32"`,
  `riscv,cbom-block-size = <64>`, `timebase-frequency` = FREQ_CORE, CLINT `riscv,clint0`, PLIC
  `riscv,plic0` (`riscv,ndev = <8>`), UART `ns16550a` with `reg-shift = <2>`, `reg-io-width = <4>`,
  `clock-frequency` = FREQ_PERIPH (bitstreams built before the `uart_baudgen.vhd` divisor fix of 14/12/2026
  divide by 16 * (divisor + 1): `sw/vex2_linux` `UART_DIV_PLUS_ONE=1`)
- Linux rv32 lowmem is below 1 GiB: the rest of the DRAM is usable by bare metal code or an rv64 core
  (VexiiRiscv supports it, with a wider physical address)

## JTAG debug

The debug module is reached through the FPGA JTAG (board USB, FT4232H channel A): a BSCANE2 on USER4
in `vex2_linux_cd_wrapper`, placed in the master SLR (`xdc/u55/u55_clock_domains.tcl`), tunneled as
in the VexiiRiscv LiteX SoC. With OpenOCD >= 0.12 or riscv-openocd, the Vivado hardware manager closed:

    openocd -f sw/vex2_linux/openocd/u55c_vex2.cfg
    riscv32-linux-gdb vmlinux -ex 'target extended-remote :3333'

Both harts are gdb threads (`info threads`). Halting them shows where they are (pc, CSRs, registers,
backtrace) and memory accesses go through the harts (`progbuf`), so they see the data still in the
write-back caches. In RTL simulation the JTAG port is idle.

A hart stuck on a bus access cannot be halted (OpenOCD: "Unable to halt", `dmstatus` allrunning).
For that case `vex2_linux_cd_wrapper` has a stall watchdog (no commit, trap or `wfi` for 16384
cycles) and an ILA on the core side of both AXI ports and on the hart status. The ILA stores only the
cycles with bus or trap activity, with a cycle counter. Arm it, then run the workload:

    vivado -mode batch -source tcl_scripts/ila_vex2_linux.tcl \
        -tclargs build/vex2_linux/bitstream/u55_vex2_linux.ltx build/vex2_linux/ila/stall

## Simulation

`make sim-vex2_linux` runs `sim/vex2_linux/sw/test.c` (NUM_HARTS from `--cpu-count`):
DRAM lines in every HBM window written, flushed and invalidated through D$ and L2 and read back, AMOs and
LR/SC, coherent counters and message passing between the harts, CLINT IPIs, `time` csr, CLINT timer
interrupt, PLIC (UART interrupt to M context 0), S mode with a Sv32 megapage mapping. The testbench
checks `tohost` and the last DRAM line (0xFFFF_FFC0) in the HBM model, and reports the last committed pc
of every hart on timeout. The HBM model serves S00 from one sparse memory.
