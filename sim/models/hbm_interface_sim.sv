// Copyright 2024 Politecnico di Milano.
// Copyright and related rights are licensed under the Solderpad Hardware
// License, Version 0.51 (the "License"); you may not use this file except in
// compliance with the License.  You may obtain a copy of the License at
// http://solderpad.org/licenses/SHL-0.51. Unless required by applicable law
// or agreed to in writing, software, hardware and materials distributed under
// this License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
// CONDITIONS OF ANY KIND, either express or implied. See the License for the
// specific language governing permissions and limitations under the License.

// Description: simulation model of the hbm_interface block design (qdma_interface.tcl).
//              S00..S03 are behavioral AXI4 memories (INCR/FIXED bursts, in order responses) on
//              the same HBM contents (vex2_linux uses four channels, the other tops S00 only),
//              S04..S11 are never ready, PCIe is not modeled and master_areset_o_0 is never
//              asserted.
//              Preload with +DRAM_HEX=<file> (objcopy -O verilog, addresses relative to HBM).
// Author: Andrea Motta

// ports of a channel that is not modeled, outputs driven to 0 in the module body
`define HBM_SIM_UNUSED_CHANNEL(prefix)                                        \
    input  logic        axi_clk_cluster_``prefix,                           \
    input  logic [33:0] prefix``_AXI_0_araddr,  prefix``_AXI_0_awaddr,      \
    input  logic [1:0]  prefix``_AXI_0_arburst, prefix``_AXI_0_awburst,     \
    input  logic [3:0]  prefix``_AXI_0_arcache, prefix``_AXI_0_awcache,     \
    input  logic [11:0] prefix``_AXI_0_arid,    prefix``_AXI_0_awid,        \
    input  logic [7:0]  prefix``_AXI_0_arlen,   prefix``_AXI_0_awlen,       \
    input  logic        prefix``_AXI_0_arlock,  prefix``_AXI_0_awlock,      \
    input  logic [2:0]  prefix``_AXI_0_arprot,  prefix``_AXI_0_awprot,      \
    input  logic [3:0]  prefix``_AXI_0_arqos,   prefix``_AXI_0_awqos,       \
    input  logic [2:0]  prefix``_AXI_0_arsize,  prefix``_AXI_0_awsize,      \
    input  logic        prefix``_AXI_0_arvalid, prefix``_AXI_0_awvalid,     \
    output logic        prefix``_AXI_0_arready, prefix``_AXI_0_awready,     \
    output logic [11:0] prefix``_AXI_0_bid,     prefix``_AXI_0_rid,         \
    input  logic        prefix``_AXI_0_bready,  prefix``_AXI_0_rready,      \
    output logic [1:0]  prefix``_AXI_0_bresp,   prefix``_AXI_0_rresp,       \
    output logic        prefix``_AXI_0_bvalid,  prefix``_AXI_0_rvalid,      \
    output logic        prefix``_AXI_0_rlast,                               \
    output logic [63:0] prefix``_AXI_0_rdata,                               \
    input  logic [63:0] prefix``_AXI_0_wdata,                               \
    input  logic        prefix``_AXI_0_wlast,   prefix``_AXI_0_wvalid,      \
    output logic        prefix``_AXI_0_wready,                              \
    input  logic [7:0]  prefix``_AXI_0_wstrb,

`define HBM_SIM_UNUSED_CHANNEL_TIE(prefix)                                    \
    assign {prefix``_AXI_0_arready, prefix``_AXI_0_awready, prefix``_AXI_0_wready,  \
            prefix``_AXI_0_bvalid, prefix``_AXI_0_rvalid, prefix``_AXI_0_rlast,     \
            prefix``_AXI_0_bid, prefix``_AXI_0_rid, prefix``_AXI_0_bresp,           \
            prefix``_AXI_0_rresp, prefix``_AXI_0_rdata} = '0;

module hbm_interface (
    input  logic        HBM_REF_CLK_0_0,
    input  logic        axi_clk_cluster_S00,
    input  logic [33:0] S00_AXI_0_araddr,
    input  logic [1:0]  S00_AXI_0_arburst,
    input  logic [3:0]  S00_AXI_0_arcache,
    input  logic [11:0] S00_AXI_0_arid,
    input  logic [7:0]  S00_AXI_0_arlen,
    input  logic        S00_AXI_0_arlock,
    input  logic [2:0]  S00_AXI_0_arprot,
    input  logic [3:0]  S00_AXI_0_arqos,
    output logic        S00_AXI_0_arready,
    input  logic [2:0]  S00_AXI_0_arsize,
    input  logic        S00_AXI_0_arvalid,
    input  logic [33:0] S00_AXI_0_awaddr,
    input  logic [1:0]  S00_AXI_0_awburst,
    input  logic [3:0]  S00_AXI_0_awcache,
    input  logic [11:0] S00_AXI_0_awid,
    input  logic [7:0]  S00_AXI_0_awlen,
    input  logic        S00_AXI_0_awlock,
    input  logic [2:0]  S00_AXI_0_awprot,
    input  logic [3:0]  S00_AXI_0_awqos,
    output logic        S00_AXI_0_awready,
    input  logic [2:0]  S00_AXI_0_awsize,
    input  logic        S00_AXI_0_awvalid,
    output logic [11:0] S00_AXI_0_bid,
    input  logic        S00_AXI_0_bready,
    output logic [1:0]  S00_AXI_0_bresp,
    output logic        S00_AXI_0_bvalid,
    output logic [63:0] S00_AXI_0_rdata,
    output logic [11:0] S00_AXI_0_rid,
    output logic        S00_AXI_0_rlast,
    input  logic        S00_AXI_0_rready,
    output logic [1:0]  S00_AXI_0_rresp,
    output logic        S00_AXI_0_rvalid,
    input  logic [63:0] S00_AXI_0_wdata,
    input  logic        S00_AXI_0_wlast,
    output logic        S00_AXI_0_wready,
    input  logic [7:0]  S00_AXI_0_wstrb,
    input  logic        S00_AXI_0_wvalid,
    `HBM_SIM_UNUSED_CHANNEL(S01)
    `HBM_SIM_UNUSED_CHANNEL(S02)
    `HBM_SIM_UNUSED_CHANNEL(S03)
    `HBM_SIM_UNUSED_CHANNEL(S04)
    `HBM_SIM_UNUSED_CHANNEL(S05)
    `HBM_SIM_UNUSED_CHANNEL(S06)
    `HBM_SIM_UNUSED_CHANNEL(S07)
    `HBM_SIM_UNUSED_CHANNEL(S08)
    `HBM_SIM_UNUSED_CHANNEL(S09)
    `HBM_SIM_UNUSED_CHANNEL(S10)
    `HBM_SIM_UNUSED_CHANNEL(S11)
    input  logic [15:0] pcie_mgt_0_rxn,
    input  logic [15:0] pcie_mgt_0_rxp,
    output logic [15:0] pcie_mgt_0_txn,
    output logic [15:0] pcie_mgt_0_txp,
    input  logic        sys_clk_0,
    input  logic        sys_clk_gt_0,
    input  logic        sys_rst_n_0,
    input  logic [0:0]  usr_irq_req_0,
    output logic        master_areset_o_0
);

    assign pcie_mgt_0_txn    = '0;
    assign pcie_mgt_0_txp    = '0;
    assign master_areset_o_0 = 1'b0;

    `HBM_SIM_UNUSED_CHANNEL_TIE(S04)
    `HBM_SIM_UNUSED_CHANNEL_TIE(S05)
    `HBM_SIM_UNUSED_CHANNEL_TIE(S06)
    `HBM_SIM_UNUSED_CHANNEL_TIE(S07)
    `HBM_SIM_UNUSED_CHANNEL_TIE(S08)
    `HBM_SIM_UNUSED_CHANNEL_TIE(S09)
    `HBM_SIM_UNUSED_CHANNEL_TIE(S10)
    `HBM_SIM_UNUSED_CHANNEL_TIE(S11)

    // sparse: the whole 16GB HBM address space, bytes never written read as 0
    bit [7:0] mem [bit [33:0]];

    initial begin
        string hex;
        if ($value$plusargs("DRAM_HEX=%s", hex)) begin
            $display("[hbm_interface] loading %s", hex);
            $readmemh(hex, mem);
        end
    end

    function automatic logic [33:0] next_addr(logic [33:0] addr, logic [2:0] size, logic [1:0] burst);
        return (burst == axi_pkg::BURST_FIXED) ? addr : addr + (34'd1 << size);
    endfunction

    // behavioral AXI4 memory on channel <prefix>, clocked by its axi_clk_cluster_<prefix>: one read and one
    // write burst at a time, in order responses. All the channels share mem (the HBM address the
    // channel drives selects the bytes, as in the block design)
`define HBM_SIM_CHANNEL(prefix)                                                                   \
    if (1) begin : gen_``prefix                                                                   \
        logic        clk;                                                                         \
        assign clk = axi_clk_cluster_``prefix;                                                    \
        logic        rd_busy;                                                                     \
        logic [33:0] rd_addr;                                                                     \
        logic [7:0]  rd_len;                                                                      \
        logic [2:0]  rd_size;                                                                     \
        logic [1:0]  rd_burst;                                                                    \
        assign prefix``_AXI_0_arready = ~rd_busy;                                                 \
        assign prefix``_AXI_0_rvalid  = rd_busy;                                                  \
        assign prefix``_AXI_0_rlast   = rd_busy && (rd_len == '0);                                \
        assign prefix``_AXI_0_rresp   = axi_pkg::RESP_OKAY;                                       \
        always_comb begin                                                                         \
            for (int b = 0; b < 8; b++) begin                                                     \
                logic [33:0] a;                                                                   \
                a = (rd_addr & ~34'h7) + b;                                                       \
                prefix``_AXI_0_rdata[8*b +: 8] = mem.exists(a) ? mem[a] : 8'h00;                  \
            end                                                                                   \
        end                                                                                       \
        always_ff @(posedge clk or negedge sys_rst_n_0) begin                                     \
            if (!sys_rst_n_0) begin                                                               \
                rd_busy <= 1'b0;                                                                  \
            end else if (!rd_busy) begin                                                          \
                if (prefix``_AXI_0_arvalid) begin                                                 \
                    rd_busy              <= 1'b1;                                                 \
                    rd_addr              <= prefix``_AXI_0_araddr;                                \
                    rd_len               <= prefix``_AXI_0_arlen;                                 \
                    rd_size              <= prefix``_AXI_0_arsize;                                \
                    rd_burst             <= prefix``_AXI_0_arburst;                               \
                    prefix``_AXI_0_rid   <= prefix``_AXI_0_arid;                                  \
                end                                                                               \
            end else if (prefix``_AXI_0_rready) begin                                             \
                rd_addr <= next_addr(rd_addr, rd_size, rd_burst);                                 \
                rd_len  <= rd_len - 1;                                                            \
                if (rd_len == '0) rd_busy <= 1'b0;                                                \
            end                                                                                   \
        end                                                                                       \
        logic        wr_busy;                                                                     \
        logic [33:0] wr_addr;                                                                     \
        logic [2:0]  wr_size;                                                                     \
        logic [1:0]  wr_burst;                                                                    \
        assign prefix``_AXI_0_awready = ~wr_busy & ~prefix``_AXI_0_bvalid;                        \
        assign prefix``_AXI_0_wready  = wr_busy;                                                  \
        assign prefix``_AXI_0_bresp   = axi_pkg::RESP_OKAY;                                       \
        /* always, not always_ff: mem is written by every channel */                              \
        always @(posedge clk or negedge sys_rst_n_0) begin                                        \
            if (!sys_rst_n_0) begin                                                               \
                wr_busy                <= 1'b0;                                                   \
                prefix``_AXI_0_bvalid  <= 1'b0;                                                   \
            end else begin                                                                        \
                if (prefix``_AXI_0_bvalid && prefix``_AXI_0_bready) prefix``_AXI_0_bvalid <= 1'b0; \
                if (!wr_busy) begin                                                               \
                    if (prefix``_AXI_0_awvalid && prefix``_AXI_0_awready) begin                   \
                        wr_busy            <= 1'b1;                                               \
                        wr_addr            <= prefix``_AXI_0_awaddr;                              \
                        wr_size            <= prefix``_AXI_0_awsize;                              \
                        wr_burst           <= prefix``_AXI_0_awburst;                             \
                        prefix``_AXI_0_bid <= prefix``_AXI_0_awid;                                \
                    end                                                                           \
                end else if (prefix``_AXI_0_wvalid) begin                                         \
                    for (int b = 0; b < 8; b++)                                                   \
                        /* blocking: associative array element (independent read and write) */   \
                        if (prefix``_AXI_0_wstrb[b]) mem[(wr_addr & ~34'h7) + b] = prefix``_AXI_0_wdata[8*b +: 8]; \
                    wr_addr <= next_addr(wr_addr, wr_size, wr_burst);                             \
                    if (prefix``_AXI_0_wlast) begin                                               \
                        wr_busy               <= 1'b0;                                            \
                        prefix``_AXI_0_bvalid <= 1'b1;                                            \
                    end                                                                           \
                end                                                                               \
            end                                                                                   \
        end                                                                                       \
    end

`ifdef HBM_SIM_OOO
    // out of order channels (hbm_sim_ooo_chan below)
`define HBM_SIM_OOO_CHANNEL(prefix, k)                                                           \
    hbm_sim_ooo_chan #(.Chan(k)) i_ooo_``prefix (                                               \
        .clk(axi_clk_cluster_``prefix), .rst_ni(sys_rst_n_0),                                   \
        .araddr(prefix``_AXI_0_araddr), .arburst(prefix``_AXI_0_arburst), .arid(prefix``_AXI_0_arid), \
        .arlen(prefix``_AXI_0_arlen), .arsize(prefix``_AXI_0_arsize), .arvalid(prefix``_AXI_0_arvalid), \
        .arready(prefix``_AXI_0_arready),                                                       \
        .rdata(prefix``_AXI_0_rdata), .rid(prefix``_AXI_0_rid), .rlast(prefix``_AXI_0_rlast),  \
        .rresp(prefix``_AXI_0_rresp), .rvalid(prefix``_AXI_0_rvalid), .rready(prefix``_AXI_0_rready), \
        .awaddr(prefix``_AXI_0_awaddr), .awburst(prefix``_AXI_0_awburst), .awid(prefix``_AXI_0_awid), \
        .awlen(prefix``_AXI_0_awlen), .awsize(prefix``_AXI_0_awsize), .awvalid(prefix``_AXI_0_awvalid), \
        .awready(prefix``_AXI_0_awready),                                                       \
        .wdata(prefix``_AXI_0_wdata), .wstrb(prefix``_AXI_0_wstrb), .wlast(prefix``_AXI_0_wlast), \
        .wvalid(prefix``_AXI_0_wvalid), .wready(prefix``_AXI_0_wready),                         \
        .bid(prefix``_AXI_0_bid), .bresp(prefix``_AXI_0_bresp), .bvalid(prefix``_AXI_0_bvalid), \
        .bready(prefix``_AXI_0_bready));
    `HBM_SIM_OOO_CHANNEL(S00, 0)
    `HBM_SIM_OOO_CHANNEL(S01, 1)
    `HBM_SIM_OOO_CHANNEL(S02, 2)
    `HBM_SIM_OOO_CHANNEL(S03, 3)
    `undef HBM_SIM_OOO_CHANNEL
`else
    `HBM_SIM_CHANNEL(S00)
    `HBM_SIM_CHANNEL(S01)
    `HBM_SIM_CHANNEL(S02)
    `HBM_SIM_CHANNEL(S03)
`endif
    `undef HBM_SIM_CHANNEL

endmodule

// Out of order channel of hbm_interface (+define+HBM_SIM_OOO), on the shared hbm_interface.mem: what the
// SmartConnect + HBM may legally do, as adversarial as AXI allows
//   - up to MaxRd reads and MaxWr writes accepted, each completes after a random latency
//     (0 .. +HBM_OOO_LAT cycles, default 64)
//   - responses in any order across ids, in order within an id; read bursts not interleaved
//   - a write reaches the memory when its B is given (a read accepted before that B may return the old data);
//     read data is taken from the memory beat by beat, when the beat is given
//   - random valid/ready gaps (+HBM_OOO_GAP percent, default 25)
//   - +HBM_OOO_INORDER=1: responses in acceptance order (reads and writes still independent), as a
//     SmartConnect slot with a single thread
//   - +HBM_OOO_SEED=<n> (default 1)
// At the end: transactions and responses given out of acceptance order, per channel
module hbm_sim_ooo_chan #(
    parameter int unsigned Chan  = 0,
    parameter int unsigned MaxRd = 8,
    parameter int unsigned MaxWr = 8
) (
    input  logic        clk,
    input  logic        rst_ni,
    input  logic [33:0] araddr,
    input  logic [1:0]  arburst,
    input  logic [11:0] arid,
    input  logic [7:0]  arlen,
    input  logic [2:0]  arsize,
    input  logic        arvalid,
    output logic        arready,
    output logic [63:0] rdata,
    output logic [11:0] rid,
    output logic        rlast,
    output logic [1:0]  rresp,
    output logic        rvalid,
    input  logic        rready,
    input  logic [33:0] awaddr,
    input  logic [1:0]  awburst,
    input  logic [11:0] awid,
    input  logic [7:0]  awlen,
    input  logic [2:0]  awsize,
    input  logic        awvalid,
    output logic        awready,
    input  logic [63:0] wdata,
    input  logic [7:0]  wstrb,
    input  logic        wlast,
    input  logic        wvalid,
    output logic        wready,
    output logic [11:0] bid,
    output logic [1:0]  bresp,
    output logic        bvalid,
    input  logic        bready
);
    typedef struct {
        int unsigned     sn;      // acceptance number
        logic [11:0]     id;
        logic [33:0]     addr;    // next beat
        logic [7:0]      len;     // beats left - 1
        logic [2:0]      size;
        logic [1:0]      burst;
        bit              wdone;   // write: all W beats received
        longint unsigned due;     // response allowed from this cycle
    } ax_t;
    typedef struct { logic [33:0] addr; logic [63:0] data; logic [7:0] strb; } wbeat_t;

    int unsigned lat = 64, gap = 25, inorder = 0, seed = 1;
    longint unsigned now;
    ax_t    ar_q[$], aw_q[$], r_cur;
    bit     r_act, b_act;
    int unsigned b_sn, rd_sn, wr_sn;
    wbeat_t wbeats[int unsigned][$];
    longint unsigned n_rd, n_wr, n_rd_ooo, n_wr_ooo;

    assign rresp = axi_pkg::RESP_OKAY;
    assign bresp = axi_pkg::RESP_OKAY;

    initial begin
        void'($value$plusargs("HBM_OOO_LAT=%d", lat));
        void'($value$plusargs("HBM_OOO_GAP=%d", gap));
        void'($value$plusargs("HBM_OOO_INORDER=%d", inorder));
        void'($value$plusargs("HBM_OOO_SEED=%d", seed));
    end

    function automatic logic [33:0] nxt(logic [33:0] a, logic [2:0] size, logic [1:0] burst);
        return (burst == axi_pkg::BURST_FIXED) ? a : a + (34'd1 << size);
    endfunction

    function automatic logic [63:0] rd64(logic [33:0] a);
        logic [63:0] d;
        for (int b = 0; b < 8; b++) begin
            logic [33:0] x;
            x = (a & ~34'h7) + b;
            d[8*b +: 8] = hbm_interface.mem.exists(x) ? hbm_interface.mem[x] : 8'h00;
        end
        return d;
    endfunction

    // index of the response to give: an entry that is due and the oldest of its id (in order mode: the oldest)
    function automatic int pick(ref ax_t q[$], input bit need_wdone);
        int cand[$];
        for (int i = 0; i < q.size(); i++) begin
            bit older_same_id = 0;
            for (int j = 0; j < i; j++) if (q[j].id == q[i].id) older_same_id = 1;
            if (inorder && i != 0) break;
            if (!older_same_id && q[i].due <= now && (!need_wdone || q[i].wdone)) cand.push_back(i);
        end
        if (cand.size() == 0) return -1;
        return cand[$urandom_range(cand.size() - 1)];
    endfunction

    function automatic bit go();
        return $urandom_range(99) >= gap;
    endfunction

    always @(posedge clk or negedge rst_ni) begin
        if (!rst_ni) begin
            arready <= 1'b0; awready <= 1'b0; wready <= 1'b0; rvalid <= 1'b0; bvalid <= 1'b0;
            rlast <= 1'b0; rdata <= '0; rid <= '0; bid <= '0;
            ar_q.delete(); aw_q.delete(); wbeats.delete();
            r_act = 0; b_act = 0; now = 0; rd_sn = 0; wr_sn = 0;
            process::self().srandom(seed * 16 + Chan);
        end else begin
            int i;
            bit r_hs, b_hs;
            now++;
            r_hs = rvalid && rready;
            b_hs = bvalid && bready;
            // requests (handshakes of the values before this edge)
            if (arvalid && arready)
                ar_q.push_back('{rd_sn++, arid, araddr, arlen, arsize, arburst, 1'b0, now + $urandom_range(lat)});
            if (awvalid && awready)
                aw_q.push_back('{wr_sn++, awid, awaddr, awlen, awsize, awburst, 1'b0, 0});
            if (wvalid && wready) begin
                for (i = 0; i < aw_q.size() && aw_q[i].wdone; i++) ;
                if (i == aw_q.size()) $fatal(1, "[hbm_sim_ooo_chan %0d] W beat without AW", Chan);
                wbeats[aw_q[i].sn].push_back('{aw_q[i].addr, wdata, wstrb});
                aw_q[i].addr = nxt(aw_q[i].addr, aw_q[i].size, aw_q[i].burst);
                if (wlast) begin
                    aw_q[i].wdone = 1;
                    aw_q[i].due   = now + $urandom_range(lat);
                end
            end
            // R: the burst in progress, else a new one
            if (r_hs) begin
                if (r_cur.len == 0) r_act = 0;
                else begin
                    r_cur.addr = nxt(r_cur.addr, r_cur.size, r_cur.burst);
                    r_cur.len--;
                end
            end
            if (!r_act) begin
                i = pick(ar_q, 0);
                if (i >= 0) begin
                    if (i != 0) begin
                        n_rd_ooo++;
                        $display("[hbm_sim_ooo_chan %0d] @%0d read out of order: sn %0d id %h addr %h before sn %0d id %h addr %h",
                                 Chan, now, ar_q[i].sn, ar_q[i].id, ar_q[i].addr, ar_q[0].sn, ar_q[0].id, ar_q[0].addr);
                    end
                    n_rd++;
                    r_cur = ar_q[i];
                    ar_q.delete(i);
                    r_act = 1;
                end
            end
            if (!(rvalid && !rready)) begin            // a beat given stays until taken
                if (r_act && go()) begin
                    rvalid <= 1'b1;
                    rid    <= r_cur.id;
                    rlast  <= (r_cur.len == 0);
                    rdata  <= rd64(r_cur.addr);
                end else begin
                    rvalid <= 1'b0;
                end
            end
            // B: the write is committed to the memory when its response is given
            if (b_hs) begin
                for (i = 0; i < aw_q.size(); i++) if (aw_q[i].sn == b_sn) break;
                aw_q.delete(i);
                b_act = 0;
            end
            if (!b_act) begin
                bvalid <= 1'b0;
                i = go() ? pick(aw_q, 1) : -1;
                if (i >= 0) begin
                    wbeat_t ws[$];
                    if (i != 0) begin
                        n_wr_ooo++;
                        $display("[hbm_sim_ooo_chan %0d] @%0d write out of order: sn %0d id %h addr %h before sn %0d id %h",
                                 Chan, now, aw_q[i].sn, aw_q[i].id, aw_q[i].addr, aw_q[0].sn, aw_q[0].id);
                    end
                    n_wr++;
                    ws = wbeats[aw_q[i].sn];
                    foreach (ws[k])
                        for (int b = 0; b < 8; b++)
                            if (ws[k].strb[b]) hbm_interface.mem[(ws[k].addr & ~34'h7) + b] = ws[k].data[8*b +: 8];
                    wbeats.delete(aw_q[i].sn);
                    b_sn   = aw_q[i].sn;
                    b_act  = 1;
                    bvalid <= 1'b1;
                    bid    <= aw_q[i].id;
                end
            end
            // ready: room for the request, W only for an accepted AW still missing data
            arready <= (ar_q.size() < MaxRd) && go();
            awready <= (aw_q.size() < MaxWr) && go();
            begin
                bit wpend;
                wpend = 0;
                foreach (aw_q[k]) if (!aw_q[k].wdone) wpend = 1;
                wready <= wpend && go();
            end
        end
    end

    final if (n_rd + n_wr != 0) begin
        $display("[hbm_sim_ooo_chan %0d] reads %0d (%0d out of order), writes %0d (%0d out of order)",
                 Chan, n_rd, n_rd_ooo, n_wr, n_wr_ooo);
        $display("[hbm_sim_ooo_chan %0d] now %0d: ar %b/%b aw %b/%b w %b/%b r %b/%b b %b/%b, r_act %0d b_act %0d",
                 Chan, now, arvalid, arready, awvalid, awready, wvalid, wready, rvalid, rready, bvalid, bready,
                 r_act, b_act);
        foreach (ar_q[k]) $display("    ar sn %0d id %h addr %h len %0d due %0d", ar_q[k].sn, ar_q[k].id,
                                   ar_q[k].addr, ar_q[k].len, ar_q[k].due);
        foreach (aw_q[k]) $display("    aw sn %0d id %h addr %h len %0d wdone %0d due %0d", aw_q[k].sn, aw_q[k].id,
                                   aw_q[k].addr, aw_q[k].len, aw_q[k].wdone, aw_q[k].due);
        if (r_act) $display("    r_cur sn %0d id %h addr %h len %0d", r_cur.sn, r_cur.id, r_cur.addr, r_cur.len);
    end
endmodule
