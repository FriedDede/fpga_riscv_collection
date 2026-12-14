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
//              output is printed on the console. On pass, the last DRAM line (0xFFFF_FFC0, HBM channel
//              S03) written by sw/test.c is checked in the HBM model.
// Author: Andrea Motta

`timescale 1ns/1ps

module tb_vex2_linux;

    localparam time         CLOCK_PERIOD = 10ns;     // 100 MHz board clocks
    localparam time         UART_BIT     = 8640ns;   // 50 MHz / (16 * 27), init_uart(50MHz, 115200)
    localparam logic [33:0] TOHOST       = 34'h0_1000_1000;  // DRAM 0x1000_1000
    localparam logic [33:0] LAST_LINE    = 34'h0_FFFF_FFC0;  // check_dram_windows of sw/test.c
    longint                 MAX_CYCLES   = 5_000_000;  // cluster cycles, +MAX_CYCLES=<n>
    initial void'($value$plusargs("MAX_CYCLES=%d", MAX_CYCLES));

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
    initial begin
        logic [7:0] char;
        @(posedge dut.rst_periph_n);
        forever begin
            @(negedge uart_tx);
            #(UART_BIT * 3 / 2);
            for (int i = 0; i < 8; i++) begin
                char[i] = uart_tx;
                #(UART_BIT);
            end
            $write("%c", char);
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
                $display("[tb_vex2_linux] %t mem AR addr 0x%08h len %0d", $time, dut.axi_mem[0].ar_addr, dut.axi_mem[0].ar_len);
            if (dut.axi_mem[0].aw_valid && dut.axi_mem[0].aw_ready)
                $display("[tb_vex2_linux] %t mem AW addr 0x%08h len %0d", $time, dut.axi_mem[0].aw_addr, dut.axi_mem[0].aw_len);
            if (dut.axi_io[0].ar_valid && dut.axi_io[0].ar_ready)
                $display("[tb_vex2_linux] %t io  AR addr 0x%08h len %0d", $time, dut.axi_io[0].ar_addr, dut.axi_io[0].ar_len);
            if (dut.axi_io[0].aw_valid && dut.axi_io[0].aw_ready)
                $display("[tb_vex2_linux] %t io  AW addr 0x%08h len %0d", $time, dut.axi_io[0].aw_addr, dut.axi_io[0].aw_len);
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
`define TB_HART_PC(h)                                                                               \
    if (NumHarts > h) begin : gen_pc_``h                                                            \
        always @(posedge dut.clk_core)                                                              \
            if (dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_commits_ports_0_valid) begin \
                last_pc[h] <= dut.i_vex.i_vex.vexiis_``h``_logic_core.WhiteboxerPlugin_logic_commits_ports_0_pc; \
                commits[h]++;                                                                       \
            end                                                                                     \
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
        static longint cycles = 0;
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
            if (cycles == MAX_CYCLES) begin
                $display("\n[tb_vex2_linux] TIMEOUT after %0d cluster cycles", cycles);
                for (int h = 0; h < NumHarts; h++) $display("[tb_vex2_linux] hart %0d last pc 0x%08h, %0d commits (lane 0)", h, last_pc[h], commits[h]);
                $finish;
            end
        end
    end

endmodule
