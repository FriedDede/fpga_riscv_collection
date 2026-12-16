// Copyright 2026 Politecnico di Milano.
// Copyright and related rights are licensed under the Solderpad Hardware
// License, Version 0.51 (the "License"); you may not use this file except in
// compliance with the License.  You may obtain a copy of the License at
// http://solderpad.org/licenses/SHL-0.51. Unless required by applicable law
// or agreed to in writing, software, hardware and materials distributed under
// this License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
// CONDITIONS OF ANY KIND, either express or implied. See the License for the
// specific language governing permissions and limitations under the License.

// Description: testbench of the VexiiRiscv Linux cluster u55c top (hw/cluster/tops/u55_vex2_linux_top.sv).
//              The FPGA top is simulated as is, hbm_interface (four modeled channels) and the clock
//              wizards are replaced by models. The payload in DRAM (+DRAM_HEX, HBM address = physical
//              address) reports its result writing TOHOST: 1 = pass, any other value = fail. UART
//              output is printed on the console. On pass, the last DRAM line (0xFFFF_FFC0, top of the
//              DRAM) written by sw/test.c is checked in the HBM model. With +CONSOLE_PASS=<text> the test
//              passes when a UART line contains <text> instead (payloads without tohost, e.g. OpenSBI).
// Author: Andrea Motta

`timescale 1ns/1ps

module tb_vex2_linux;

    localparam time         CLOCK_PERIOD = 10ns;     // 100 MHz board clocks
    realtime                UART_BIT     = 8640ns;   // 50 MHz / (16 * 27), init_uart(50MHz, 115200)
    int unsigned            UART_BAUD;                // +UART_BAUD=<baud>: another console speed
    initial if ($value$plusargs("UART_BAUD=%d", UART_BAUD)) UART_BIT = 1s / UART_BAUD;
    string                  CONSOLE_PASS = "";       // +CONSOLE_PASS=<text>: pass when a UART line contains it
    initial void'($value$plusargs("CONSOLE_PASS=%s", CONSOLE_PASS));
    localparam logic [33:0] TOHOST       = 34'h0_1000_1000;  // DRAM 0x1000_1000
    localparam logic [33:0] LAST_LINE    = 34'h0_FFFF_FFC0;  // check_dram_windows of sw/test.c
    longint                 MAX_CYCLES   = 5_000_000;  // cluster cycles, +MAX_CYCLES=<n>
    initial void'($value$plusargs("MAX_CYCLES=%d", MAX_CYCLES));
    longint                 PC_SAMPLE    = 0;          // +PC_SAMPLE=<n>: last pc of the harts every n cluster cycles
    initial void'($value$plusargs("PC_SAMPLE=%d", PC_SAMPLE));
    longint                 DUMP_END     = 0;          // +DUMP_END=<n>, see the cycle counter
    initial void'($value$plusargs("DUMP_END=%d", DUMP_END));

    logic clk;
    logic rst_n;
    logic uart_rx;
    logic uart_tx;

    vex2_linux_u55_xilinx_bd dut (
        .sys_clk_p      (clk),
        .sys_clk_n      (~clk),
        .prst_n         (rst_n),
        .HBM_ref_clk_p  (clk),
        .HBM_ref_clk_n  (~clk),
        .pcie_x16_txp   (),
        .pcie_x16_txn   (),
        .pcie_x16_rxp   ('0),
        .pcie_x16_rxn   ('1),
        .uart_rx        (uart_rx),
        .uart_tx        (uart_tx)
    );

    assign uart_rx = 1'b1;

    initial begin
        clk = 1'b0;
        forever #(CLOCK_PERIOD/2) clk = ~clk;
    end

    initial begin
        rst_n = 1'b0;
        repeat (100) @(posedge clk);
        rst_n = 1'b1;
    end

    // -----------------
    // UART console
    // -----------------
    function automatic bit contains(string line, string text);
        for (int i = 0; i + text.len() <= line.len(); i++)
            if (line.substr(i, i + text.len() - 1) == text) return 1'b1;
        return 1'b0;
    endfunction

    longint cycles = 0;  // cluster cycles from reset

    int unsigned uart_edges = 0;  // falling edges of uart_tx (timeout report)
    always @(negedge uart_tx) uart_edges++;

    initial begin
        logic [7:0] char;
        string line = "";
        @(posedge dut.rst_periph_n);
        forever begin
            @(negedge uart_tx);
            #(UART_BIT * 3 / 2);
            for (int i = 0; i < 8; i++) begin
                char[i] = uart_tx;
                #(UART_BIT);
            end
            $write("%c", char);
            if (char == 8'h0a) begin
                if (CONSOLE_PASS != "" && contains(line, CONSOLE_PASS)) begin
                    $display("\n[tb_vex2_linux] console \"%s\" after %0d cluster cycles: PASS", CONSOLE_PASS, cycles);
                    $finish;
                end
                line = "";
            end else begin
                line = {line, string'(char)};
            end
        end
    end

    // -----------------
    // AXI trace (+trace_axi): requests of the complex, cluster side
    // -----------------
    bit trace_axi;
    initial trace_axi = $test$plusargs("trace_axi");
    always @(posedge dut.clk_cluster) begin
        if (trace_axi) begin
            if (dut.axi_mem[0].ar_valid && dut.axi_mem[0].ar_ready)
                $display("[tb_vex2_linux] %t mem AR id %02h addr 0x%08h len %0d", $time, dut.axi_mem[0].ar_id,
                         dut.axi_mem[0].ar_addr, dut.axi_mem[0].ar_len);
            if (dut.axi_mem[0].aw_valid && dut.axi_mem[0].aw_ready)
                $display("[tb_vex2_linux] %t mem AW id %02h addr 0x%08h len %0d", $time, dut.axi_mem[0].aw_id,
                         dut.axi_mem[0].aw_addr, dut.axi_mem[0].aw_len);
            if (dut.axi_mem[0].r_valid && dut.axi_mem[0].r_ready && dut.axi_mem[0].r_last)
                $display("[tb_vex2_linux] %t mem R  id %02h last", $time, dut.axi_mem[0].r_id);
            if (dut.axi_mem[0].b_valid && dut.axi_mem[0].b_ready)
                $display("[tb_vex2_linux] %t mem B  id %02h", $time, dut.axi_mem[0].b_id);
            if (dut.axi_io[0].ar_valid && dut.axi_io[0].ar_ready)
                $display("[tb_vex2_linux] %t io  AR addr 0x%08h len %0d", $time, dut.axi_io[0].ar_addr, dut.axi_io[0].ar_len);
            if (dut.axi_io[0].aw_valid && dut.axi_io[0].aw_ready)
                $display("[tb_vex2_linux] %t io  AW addr 0x%08h len %0d", $time, dut.axi_io[0].aw_addr, dut.axi_io[0].aw_len);
            if (dut.axi_io[0].w_valid && dut.axi_io[0].w_ready)
                $display("[tb_vex2_linux] %t io  W  data 0x%016h strb 0x%02h", $time, dut.axi_io[0].w_data, dut.axi_io[0].w_strb);
            if (dut.axi_io[0].r_valid && dut.axi_io[0].r_ready)
                $display("[tb_vex2_linux] %t io  R  data 0x%016h", $time, dut.axi_io[0].r_data);
        end
    end

    // -----------------
    // last committed pc of each hart (timeout report), NUM_HARTS from the Makefile (up to 4)
    // -----------------
`ifndef NUM_HARTS
`define NUM_HARTS 1
`endif
    localparam int unsigned NumHarts = `NUM_HARTS;
    logic [3:0][31:0] last_pc = '0;
    longint           commits [4] = '{default: 0};
    // +TRAP_TRACE: every exception but the S mode ecalls (SBI calls), with the last committed pc before it.
    // +TRACE_FROM=<cycle>: from that cluster cycle also every commit. At most TRACE_MAX (+TRACE_MAX=<n>) lines
    bit               TRAP_TRACE;
    longint           TRACE_FROM = -1, TRACE_MAX = 20000, trace_lines = 0;
    initial begin
        TRAP_TRACE = $test$plusargs("TRAP_TRACE");
        void'($value$plusargs("TRACE_FROM=%d", TRACE_FROM));
        void'($value$plusargs("TRACE_MAX=%d", TRACE_MAX));
    end
`define TB_HART_PC(h)                                                                               \
    if (NumHarts > h) begin : gen_pc_``h                                                            \
        always @(posedge dut.clk_core) begin                                                        \
            if (dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_commits_ports_0_valid) begin \
                last_pc[h] <= dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_commits_ports_0_pc; \
                commits[h]++;                                                                       \
                if (TRACE_FROM >= 0 && cycles >= TRACE_FROM && trace_lines < TRACE_MAX) begin       \
                    trace_lines++;                                                                  \
                    $display("[tb_vex2_linux] @%0d hart %0d commit 0x%08h", cycles, h,              \
                             dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_commits_ports_0_pc); \
                end                                                                                 \
            end                                                                                     \
            if (TRAP_TRACE && trace_lines < TRACE_MAX &&                                            \
                dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_trap_ports_0_valid && \
                !dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_trap_ports_0_interrupt && \
                dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_trap_ports_0_cause != 9) begin \
                trace_lines++;                                                                      \
                $display("[tb_vex2_linux] @%0d hart %0d trap cause %0d after pc 0x%08h", cycles, h, \
                         dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_trap_ports_0_cause, last_pc[h]); \
            end                                                                                     \
        end                                                                                         \
    end
    `TB_HART_PC(0)
    `TB_HART_PC(1)
    `TB_HART_PC(2)
    `TB_HART_PC(3)
`undef TB_HART_PC

    // -----------------
    // end of test
    // -----------------
    function automatic logic [31:0] read_hbm32(logic [33:0] addr);
        for (int b = 0; b < 4; b++)
            read_hbm32[8*b +: 8] = dut.i_hbm_interface.mem.exists(addr + b) ? dut.i_hbm_interface.mem[addr + b] : 8'h00;
    endfunction

    initial begin
        logic [31:0] tohost, last;
        @(posedge rst_n);
        forever begin
            @(posedge dut.clk_cluster);
            cycles++;
            tohost = read_hbm32(TOHOST);
            if (tohost != '0) begin
                last = read_hbm32(LAST_LINE);
                if (tohost == 32'h1 && last != (32'hD000_0000 ^ LAST_LINE[31:0])) begin
                    $display("\n[tb_vex2_linux] HBM 0x%09h = 0x%08h, expected 0x%08h", LAST_LINE, last,
                             32'hD000_0000 ^ LAST_LINE[31:0]);
                    tohost = 32'hDEAD;
                end
                $display("\n[tb_vex2_linux] tohost = 0x%08h after %0d cluster cycles: %s", tohost, cycles,
                         tohost == 32'h1 ? "PASS" : "FAIL");
                $finish;
            end
            if (PC_SAMPLE != 0 && cycles % PC_SAMPLE == 0)
            begin
                $display("[tb_vex2_linux] pc @%0d: 0x%08h 0x%08h", cycles, last_pc[0], last_pc[1]);
                $fflush();  // the log is buffered: progress of long runs
            end
            // +DUMP_END=<n>: VCD of the VexiiRiscv complex for the last n cycles before MAX_CYCLES
            // (dump.vcd in the build dir), e.g. the static state of a deadlock
            if (DUMP_END != 0 && cycles == MAX_CYCLES - DUMP_END) begin
                $dumpfile("dump.vcd");
                $dumpvars(0, dut.i_vex.i_vex);
            end
            if (cycles == MAX_CYCLES) begin
                $display("\n[tb_vex2_linux] TIMEOUT after %0d cluster cycles, %0d uart_tx falling edges", cycles, uart_edges);
                for (int h = 0; h < NumHarts; h++) $display("[tb_vex2_linux] hart %0d last pc 0x%08h, %0d commits (lane 0)", h, last_pc[h], commits[h]);
                $finish;
            end
        end
    end

endmodule
