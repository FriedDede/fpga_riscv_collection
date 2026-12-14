# FPnew design space exploration

FPnew configuration (`CUSTOM_SNITCH` in [src/fpnew_pkg.sv](src/fpnew_pkg.sv)) as used by Snitch
(`snitch_core_axi`) and CVA6 (`fpu_wrap`, which also selects `CUSTOM_SNITCH`). Both cores share the
same package, so any change to `CUSTOM_SNITCH` affects both.

## Current configuration

| Opgroup | Unit type | Pipeline regs                         |
|---------|-----------|---------------------------------------|
| ADDMUL  | MERGED    | FP32 2, FP64 3 (+`PIPELINING_STAGES`) |
| DIVSQRT | MERGED    | 2 (+`PIPELINING_STAGES`)              |
| NONCOMP | PARALLEL  | 1 (+`PIPELINING_STAGES`)              |
| CONV    | MERGED    | 2 (+`PIPELINING_STAGES`)              |
| DOTP    | DISABLED  | -                                     |

`PipeConfig: DISTRIBUTED`. Change from the previous configuration: ADDMUL `PARALLEL` -> `MERGED`.
All results use `PIPELINING_STAGES = 3`, except the last section, which compares 3 and 4.

Formats:
- Snitch: `RVF = 1`, `RVD = 0` (FP32 only, changed from RVD = 1).
- CVA6: `cv64a6_imafdc_sv39` (FP32 + FP64, FLEN 64), and a second build with `RVD: 0` in
  `cv64a6_imafdc_sv39_config_pkg.sv` (FP32 only).

**NONCOMP must stay `PARALLEL`.** `MERGED` is not implemented for NONCOMP: in
[src/fpnew_opgroup_multifmt_slice.sv](src/fpnew_opgroup_multifmt_slice.sv) the `OpGroup == NONCOMP`
branch of the lane instance is empty. A build with `NONCOMP: MERGED` has no NONCOMP opgroup in the
netlist, so the sign injection, min/max, compare and classify instructions (`fsgnj*`,
`fmin`/`fmax`, `feq`/`flt`/`fle`, `fclass`) have no unit behind them.

## Setup

- `make snitch FREQ_CORE=50 FREQ_CLUSTER=250 FREQ_PERIPH=50 && make bitgen`
- `make cva FREQ_CORE=100 FREQ_CLUSTER=250 FREQ_PERIPH=50 && make bitgen`
- Default Vivado strategies, Vivado 2024.2, xcu55c-2L, one 1x1 run each (no seed sweep).
- Utilization: `report_utilization -hierarchical` on the routed checkpoint
  (`build/<core>/u55_<core>.runs/impl_1/*_routed.dcp`).
- Per-opgroup timing: `report_timing -to` the sequential cells of each `gen_operation_groups[i]`.

## Utilization

### Snitch (FP32 only, 50 MHz core)

| Instance                                    | LUTs  | FFs  | LUTRAM | RAMB36 | DSP |
|---------------------------------------------|-------|------|--------|--------|-----|
| `snitch_cd_wrapper` (core + I$ + CDCs)      | 11461 | 8223 | 160    | 12     | 6   |
| `snitch_core_axi`                           | 9920  | 4767 | 160    | 12     | 6   |
| `snitch_fp_ss` (FP subsystem)               | 5007  | 2541 | 120    | 0      | 2   |
| - `snitch_fpu`                              | 4663  | 2291 | 0      | 0      | 2   |
| -- `fpnew_top`                              | 4376  | 1767 | 0      | 0      | 2   |
| --- ADDMUL `fpnew_fma_multi` (merged)       | 1312  | 568  | 0      | 0      | 2   |
| --- DIVSQRT `fpnew_divsqrt_multi` (merged)  | 2084  | 576  | 0      | 0      | 0   |
| --- NONCOMP FP32 `fpnew_noncomp`            | 168   | 278  | 0      | 0      | 0   |
| --- CONV `fpnew_cast_multi` (merged)        | 803   | 343  | 0      | 0      | 0   |
| --- arbiter                                 | 9     | 2    | 0      | 0      | 0   |
| -- input / output spill registers           | 287   | 524  | 0      | 0      | 0   |
| - FP regfile                                | 165   | 0    | 120    | 0      | 0   |
| - FP LSU                                    | 179   | 218  | 0      | 0      | 0   |

### CVA6 (FP32 + FP64, 100 MHz core)

| Instance                                    | LUTs  | FFs   | LUTRAM | RAMB36 | DSP |
|---------------------------------------------|-------|-------|--------|--------|-----|
| `cva6` wrapper (core + caches + CDC)        | 33361 | 14794 | 768    | 92     | 25  |
| `ex_stage`                                  | 11598 | 5448  | 0      | 0      | 25  |
| `fpu_wrap`                                  | 7174  | 3287  | 0      | 0      | 9   |
| - ADDMUL `fpnew_fma_multi` (merged)         | 2713  | 1050  | 0      | 0      | 9   |
| - DIVSQRT `fpnew_divsqrt_multi` (merged)    | 2391  | 820   | 0      | 0      | 0   |
| - NONCOMP (2 parallel slices)               | 514   | 709   | 0      | 0      | 0   |
| -- FP32 `fpnew_noncomp`                     | 232   | 260   | 0      | 0      | 0   |
| -- FP64 `fpnew_noncomp`                     | 281   | 448   | 0      | 0      | 0   |
| - CONV `fpnew_cast_multi` (merged)          | 1548  | 493   | 0      | 0      | 0   |
| - arbiter                                   | 10    | 2     | 0      | 0      | 0   |

The FPU is 22% of the CVA6 wrapper LUTs and 36% of its DSPs.

### CVA6 (FP32 only, `RVD: 0`, 100 MHz core)

| Instance                                    | LUTs  | FFs   | LUTRAM | RAMB36 | DSP |
|---------------------------------------------|-------|-------|--------|--------|-----|
| `cva6` wrapper (core + caches + CDC)        | 28155 | 13253 | 588    | 92     | 18  |
| `ex_stage`                                  | 9047  | 3943  | 0      | 0      | 18  |
| `fpu_wrap`                                  | 4520  | 1781  | 0      | 0      | 2   |
| - ADDMUL `fpnew_fma_multi` (merged)         | 1394  | 540   | 0      | 0      | 2   |
| - DIVSQRT `fpnew_divsqrt_multi` (+block)    | 2124  | 550   | 0      | 0      | 0   |
| -- `nrbd_nrsc`                              | 1366  | 152   | 0      | 0      | 0   |
| -- `preprocess`                             | 521   | 96    | 0      | 0      | 0   |
| - NONCOMP FP32 `fpnew_noncomp`              | 177   | 254   | 0      | 0      | 0   |
| - CONV `fpnew_cast_multi` (merged)          | 805   | 319   | 0      | 0      | 0   |
| - arbiter                                   | 14    | 2     | 0      | 0      | 0   |

The FPU is 16% of the CVA6 wrapper LUTs and 11% of its DSPs.

### Comparisons

- Against the README row for Snitch with RVD = 1 and ADDMUL/NONCOMP `PARALLEL` (14828 LUTs,
  9907 FFs, 15 DSP for the same wrapper): -3367 LUTs, -1684 FFs, -9 DSP. This mixes two changes,
  RVD = 0 and the merged ADDMUL.
- The README row for CVA6 (31311 LUTs, 84 RAMB36, 27 DSP) is a 125 MHz build with a different
  RAMB36 count, so it is not a clean baseline for the FPU change.
- The NONCOMP unit costs 168 LUTs / 278 FFs on Snitch (FP32) and 514 LUTs / 709 FFs on CVA6
  (FP32 + FP64). The broken `NONCOMP: MERGED` builds were smaller by about that much (Snitch wrapper
  11249 LUTs, CVA6 `fpu_wrap` 6578 LUTs).
- CVA6 FP32 + FP64 -> FP32 only: `fpu_wrap` -2654 LUTs (-37%), -1506 FFs, -7 DSP; the whole
  wrapper -5206 LUTs (-16%), -1541 FFs, -7 DSP. Outside the FPU, the issue stage (FP register
  file, FLEN 32) is -633 LUTs and -180 LUTRAM, the CSR file -157 LUTs, and the cache subsystem
  -1689 LUTs. The cache change is run-to-run variation, not the FPU: the `PIPELINING_STAGES = 4`
  FP32 run below has the cache subsystem back at 9682 LUTs. The FP32 FPU of CVA6 (4520 LUTs) is about the size of the Snitch
  `snitch_fpu` (4663 LUTs).

## Timing report

### Snitch FP32 (50 Mhz)

  | Opgroup | Slack      | Data path | Levels | Path                                                     |
  |---------|------------|-----------|--------|----------------------------------------------------------|
  | ADDMUL  | +9.789 ns  | 9.96 ns   | 33     | FMA `inp_pipe_src_fmt_q` -> `mid_pipe_sum_q` (multiply + align) |
  | DIVSQRT | +11.169 ns | 8.71 ns   | 28     | `nrbd_nrsc` control `Format_sel_S` -> `Quotient_DP`      |
  | CONV    | +11.623 ns | 8.22 ns   | 25     | cast `mid_pipe_dst_fmt_q` -> `out_pipe_result_q`         |
  | NONCOMP | +16.364 ns | 3.29 ns   | 4      | divsqrt `out_pipe_valid_q` -> NONCOMP input pipe enable  |

### CVA6 FP32 + FP64 (100 Mhz)

  | Opgroup | Slack     | Data path | Levels | Path                                                      |
  |---------|-----------|-----------|--------|-----------------------------------------------------------|
  | ADDMUL  | +0.213 ns | 9.57 ns   | 35     | FMA `mid_pipe_sum_q` -> `out_pipe_status_q` (normalize/round) |
  | CONV    | +1.462 ns | 8.41 ns   | 30     | cast `mid_pipe_dst_fmt_q` -> `out_pipe_result_q`          |
  | DIVSQRT | +2.664 ns | 7.16 ns   | 20     | scoreboard `commit_pointer_q` -> divsqrt `Done_SO`        |
  | NONCOMP | +4.582 ns | 5.26 ns   | 14     | scoreboard `commit_pointer_q` -> FP64 NONCOMP input valid |

### CVA6 FP32 only (100 Mhz)

  | Opgroup | Slack     | Data path | Levels | Path                                                      |
  |---------|-----------|-----------|--------|-----------------------------------------------------------|
  | ADDMUL  | +1.152 ns | 8.66 ns   | 31     | FMA `mid_pipe_sum_q` -> `out_pipe_status_q` (normalize/round) |
  | CONV    | +2.515 ns | 7.33 ns   | 26     | cast `mid_pipe_dst_fmt_q` -> `out_pipe_result_q`          |
  | DIVSQRT | +2.636 ns | 7.25 ns   | 33     | `nrbd_nrsc` control `Sqrt_enable_SO` -> `Quotient_DP`     |
  | NONCOMP | +5.015 ns | 4.80 ns   | 15     | scoreboard `mem_q[sbe][valid]` -> NONCOMP output valid    |

  Core clock WNS +0.725 ns (was +0.213 ns with FP64); the critical path is no longer in the FPU:
  scoreboard `mem_q[sbe][valid]` -> frontend instruction queue `status_cnt_q` (9.05 ns, 29 levels).
  Only 1 of the 200 worst core clock paths ends in the FPU. Design WNS +0.034 ns (HBM AXI clock).


## `PIPELINING_STAGES` 3 -> 4 (CVA6 FP32 only, 100 MHz)

`PIPELINING_STAGES` adds one register to every opgroup (FP32 FMA 5 -> 6 cycles, CONV 5 -> 6,
DIVSQRT 5 -> 6 plus iterations, NONCOMP 4 -> 5). IPC impact not measured.

| Metric                          | 3 stages   | 4 stages   | Change     |
|---------------------------------|------------|------------|------------|
| `fpu_wrap` LUTs / FFs / DSP     | 4520 / 1781 / 2 | 4428 / 2028 / 2 | -92 / +247 / 0 |
| - ADDMUL LUTs / FFs             | 1394 / 540 | 1335 / 584 | -59 / +44  |
| - DIVSQRT LUTs / FFs            | 2124 / 550 | 2124 / 629 | 0 / +79    |
| - NONCOMP LUTs / FFs            | 177 / 254  | 146 / 331  | -31 / +77  |
| - CONV LUTs / FFs               | 805 / 319  | 815 / 366  | +10 / +47  |
| `cva6` wrapper LUTs / FFs       | 28155 / 13253 | 30116 / 13504 | +1961 / +251 |
| Core clock WNS                  | +0.725 ns  | +1.263 ns  | +0.538 ns  |
| Core paths (of 200) ending in FPU | 1        | 3          |            |
| Design WNS (HBM AXI clock)      | +0.034 ns  | +0.051 ns  |            |

The wrapper LUT increase is the cache subsystem (7995 -> 9682 LUTs), i.e. run-to-run variation,
not the FPU.

Worst path ending in each opgroup:

  | Opgroup | Slack (3)  | Slack (4)  | Data path (4) | Levels (4) | Path (4 stages)                                       |
  |---------|------------|------------|---------------|------------|-------------------------------------------------------|
  | ADDMUL  | +1.152 ns  | +1.406 ns  | 8.45 ns       | 33         | FMA `inp_pipe_operands_q` -> `mid_pipe_sum_q` (multiply + align) |
  | CONV    | +2.515 ns  | +2.479 ns  | 7.41 ns       | 26         | cast `mid_pipe_dest_exp_q` -> `out_pipe_result_q`     |
  | DIVSQRT | +2.636 ns  | +2.564 ns  | 7.05 ns       | 19         | `csr_buffer` `csr_reg_q` -> divsqrt `Done_SO`         |
  | NONCOMP | +5.015 ns  | +4.739 ns  | 4.92 ns       | 14         | `csr_buffer` `csr_reg_q` -> NONCOMP input valid       |

- The extra register only helps the FMA, by +0.25 ns: with `DISTRIBUTED`, the normalize/round
  stage (the 3-stage critical path) is now split, and the critical path moves back to the
  multiply + align stage (8.45 ns). CONV, DIVSQRT and NONCOMP are unchanged within noise; their
  worst paths are the last cast stage or control paths from outside the FPU, which more
  registers do not cut.
- The core clock WNS gain does not come from the FPU. In both runs the core critical path is
  outside the FPU (3 stages: scoreboard -> frontend instruction queue; 4 stages: LSU
  `mmu_exception` -> D$ data SRAM write enable, 8.28 ns, 16 levels, 83% routing), so the +0.54 ns
  difference is place-and-route variation.
- Conclusion: at 100 MHz with FP32 only, the 4th stage costs 247 FFs and one cycle of latency on
  every FP operation for no core clock benefit. It would matter only if the core were pushed to
  the point where the FMA (+1.4 ns at 4 stages, about 115 MHz) becomes critical again, and
  something else in CVA6 (D$ write enable, scoreboard paths at +0.7 to +1.3 ns) fails first.
