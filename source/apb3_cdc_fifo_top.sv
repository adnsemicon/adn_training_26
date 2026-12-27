// APB3 slave register bank with two CDC FIFOs in a loopback.
//
//   DOUT write -> u_fifo_out (pclk -> loop_clk) -> u_fifo_in (loop_clk -> pclk) -> DIN read
//
// Register map (word address):
//   0x0 CTRL  RW  [0] FLUSH
//   0x1 STAT  RO  [3:0] COUNT, [6:4] COUNT_OUT, [9:7] COUNT_IN
//   0x2 DOUT  WO  [15:0] push into u_fifo_out
//   0x3 DIN   RO  [15:0] pop from u_fifo_in
//
// Deadlock protection: a DOUT write or DIN read waits only while the transfer can still
// make progress. If it cannot (all 8 slots full, or nothing stored anywhere), it ends with
// PSLVERR. Without this, a single APB master would hang: it cannot read DIN, write DOUT
// or set CTRL.FLUSH while its own transfer is stalled.
module apb3_cdc_fifo_top #(
    // pclk cycles the "no progress possible" condition must hold before PSLVERR.
    // Covers the FIFO pointers becoming visible on slightly different pclk edges.
    parameter int STUCK_CYCLES = 4
) (
    input logic pclk,
    input logic presetn,
    input logic loop_clk,

    input  logic [1:0]  paddr,
    input  logic        pwrite,
    input  logic        psel,
    input  logic        penable,
    input  logic [15:0] pwdata,
    output logic [15:0] prdata,
    output logic        pready,
    output logic        pslverr
);

  localparam int DW = 16;
  localparam int FIFO_SIZE = 2;  // depth 4
  localparam logic [FIFO_SIZE:0] DEPTH = 3'd4;

  localparam logic [1:0] ADDR_CTRL = 2'h0;
  localparam logic [1:0] ADDR_STAT = 2'h1;
  localparam logic [1:0] ADDR_DOUT = 2'h2;
  localparam logic [1:0] ADDR_DIN = 2'h3;

  logic ctrl_flush;
  logic fifo_arst_n;

  // u_fifo_out
  logic               out_push, out_in_ready;
  logic [FIFO_SIZE:0] count_out;  // pclk view, can read high, never low
  // loopback, loop_clk domain
  logic [DW-1:0]      loop_data;
  logic               loop_valid, loop_ready;
  // u_fifo_in
  logic [DW-1:0]      din_data;
  logic               in_valid, din_pop;
  logic [FIFO_SIZE:0] count_in;   // pclk view, can read low, never high
  logic [3:0]         count_total;

  logic access, dout_write, din_read, illegal, flush_err;
  logic stuck_now, stuck_err;
  logic [$clog2(STUCK_CYCLES+1)-1:0] stuck_cnt;
  logic done;

  // ------------------------------------------------------------------ decode
  assign access     = psel & penable;
  assign dout_write = access & pwrite & (paddr == ADDR_DOUT);
  assign din_read   = access & ~pwrite & (paddr == ADDR_DIN);

  // Wrong access direction for the register
  assign illegal = (pwrite & ((paddr == ADDR_STAT) | (paddr == ADDR_DIN))) |
                   (~pwrite & (paddr == ADDR_DOUT));
  // FIFO registers are unavailable during flush
  assign flush_err = ctrl_flush & ((paddr == ADDR_DOUT) | (paddr == ADDR_DIN));

  // ------------------------------------------------------------------ deadlock detection
  // count_in == DEPTH: u_fifo_in is really full, and only this master could drain it.
  // count_out == 0:    u_fifo_out is really empty, so nothing is on its way to u_fifo_in.
  assign stuck_now = ~ctrl_flush &
                     ((dout_write & ~out_in_ready & (count_in == DEPTH)) |
                      (din_read & ~in_valid & (count_out == '0)));
  assign stuck_err = stuck_now & (int'(stuck_cnt) == STUCK_CYCLES);

  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn) stuck_cnt <= '0;
    else if (!stuck_now || pready) stuck_cnt <= '0;
    else stuck_cnt <= stuck_cnt + 1'b1;
  end

  // ------------------------------------------------------------------ response
  always_comb begin
    pready = 1'b1;
    if (!ctrl_flush) begin
      if (dout_write) pready = out_in_ready | stuck_err;
      if (din_read) pready = in_valid | stuck_err;
    end
  end

  assign done    = access & pready;
  assign pslverr = done & (illegal | flush_err | stuck_err);

  // ------------------------------------------------------------------ FIFO handshakes
  assign out_push = dout_write & pready & ~pslverr;
  assign din_pop  = din_read & pready & ~pslverr;

  // ------------------------------------------------------------------ registers
  // Only bit 0 is stored; bits 15:1 are WARL and read as 0
  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn) ctrl_flush <= 1'b0;
    else if (done && pwrite && paddr == ADDR_CTRL) ctrl_flush <= pwdata[0];
  end

  assign count_total = {1'b0, count_in} + {1'b0, count_out};

  always_comb begin
    prdata = '0;
    if (psel && !pwrite) begin
      unique case (paddr)
        ADDR_CTRL: prdata = {15'b0, ctrl_flush};
        ADDR_STAT: prdata = {6'b0, count_in, count_out, count_total};
        ADDR_DIN:  prdata = (in_valid && !ctrl_flush) ? din_data : '0;
        default:   prdata = '0;
      endcase
    end
  end

  // ------------------------------------------------------------------ FIFOs
  // Asynchronous assert. Release is safe in loop_clk without a synchronizer: both FIFOs
  // are empty at that point, so no loop_clk flop has a new value to capture.
  assign fifo_arst_n = presetn & ~ctrl_flush;

  // pclk -> loop_clk
  adn_common_cdc_fifo #(
      .DATA_WIDTH (DW),
      .FIFO_SIZE  (FIFO_SIZE),
      .SYNC_STAGES(2)
  ) u_fifo_out (
      .data_in_i       (pwdata),
      .data_in_valid_i (out_push),
      .data_in_ready_o (out_in_ready),
      .data_in_arst_ni (fifo_arst_n),
      .data_in_clk_i   (pclk),
      .data_in_count_o (count_out),
      .data_out_o      (loop_data),
      .data_out_valid_o(loop_valid),
      .data_out_ready_i(loop_ready),
      .data_out_arst_ni(fifo_arst_n),
      .data_out_clk_i  (loop_clk),
      .data_out_count_o()
  );

  // loop_clk -> pclk
  adn_common_cdc_fifo #(
      .DATA_WIDTH (DW),
      .FIFO_SIZE  (FIFO_SIZE),
      .SYNC_STAGES(2)
  ) u_fifo_in (
      .data_in_i       (loop_data),
      .data_in_valid_i (loop_valid),
      .data_in_ready_o (loop_ready),
      .data_in_arst_ni (fifo_arst_n),
      .data_in_clk_i   (loop_clk),
      .data_in_count_o (),
      .data_out_o      (din_data),
      .data_out_valid_o(in_valid),
      .data_out_ready_i(din_pop),
      .data_out_arst_ni(fifo_arst_n),
      .data_out_clk_i  (pclk),
      .data_out_count_o(count_in)
  );

endmodule