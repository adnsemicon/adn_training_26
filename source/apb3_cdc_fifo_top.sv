/*
 * Module: apb3_cdc_fifo_top
 * Author: Syeda Nura Nabiah
 * Brief: APB3 slave with a two-CDC-FIFO loopback.
 * Details: Data written to DOUT crosses from pclk to clk2 through the TX FIFO,
 * loops back through the RX FIFO, and is read from DIN.
 * CTRL[0] flushes both FIFOs by resetting them.
 * pslverr is raised on a full write, an empty read, or access during flush.
 */


`include "apb3_regs.svh"

module apb3_cdc_fifo_top (
    input  logic        pclk,
    input  logic        presetn,
    input  logic        clk2,
    input  logic        rst2_n,
    input  logic        psel,
    input  logic        penable,
    input  logic        pwrite,
    input  logic [1:0]  paddr,
    input  logic [15:0] pwdata,
    output logic [15:0] prdata,
    output logic        pready,
    output logic        pslverr
);
  logic        flush, arst_n, clk2_ok, fifo_ok;
  logic        access, wr_ready, rd_valid, push, pop;
  logic        lb_valid, lb_ready;
  logic [15:0] lb_data, rd_data;
  logic [2:0]  count_out, count_in;
  logic [3:0]  count;

  // CTRL register
  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn) flush <= 1'b0;
    else if (access && pwrite && paddr == `REG_CTRL) flush <= pwdata[0];
  end

  // FIFO reset: assert at once, release after both clocks have seen it
  assign arst_n = presetn & rst2_n & ~flush;

  adn_common_synchronizer #(.WIDTH(1), .STAGES(2)) u_sync_clk2 (
      .clk_i(clk2), .arst_ni(arst_n), .en_i(1'b1), .data_i(1'b1), .data_o(clk2_ok));
  adn_common_synchronizer #(.WIDTH(1), .STAGES(2)) u_sync_pclk (
      .clk_i(pclk), .arst_ni(arst_n), .en_i(1'b1), .data_i(clk2_ok), .data_o(fifo_ok));

  // APB decode
  assign access = psel & penable;
  assign push   = access &  pwrite & (paddr == `REG_DOUT) & fifo_ok;
  assign pop    = access & ~pwrite & (paddr == `REG_DIN)  & fifo_ok;
  assign pready = 1'b1;
  assign pslverr = access & (( pwrite & (paddr == `REG_DOUT) & ~(fifo_ok & wr_ready)) |
                             (~pwrite & (paddr == `REG_DIN)  & ~(fifo_ok & rd_valid)));
  assign count  = {1'b0, count_out} + {1'b0, count_in};

  always_comb begin
    case (paddr)
      `REG_CTRL: prdata = {15'b0, flush};
      `REG_STAT: prdata = {6'b0, count_in, count_out, count};
      `REG_DIN:  prdata = (fifo_ok && rd_valid) ? rd_data : 16'h0;
      default:   prdata = 16'h0;
    endcase
  end

  // TX FIFO: pclk -> clk2
  adn_common_cdc_fifo #(.DATA_WIDTH(16), .FIFO_SIZE(2)) u_tx (
      .data_in_i(pwdata), .data_in_valid_i(push), .data_in_ready_o(wr_ready),
      .data_in_arst_ni(fifo_ok), .data_in_clk_i(pclk), .data_in_count_o(count_out),
      .data_out_o(lb_data), .data_out_valid_o(lb_valid), .data_out_ready_i(lb_ready),
      .data_out_arst_ni(fifo_ok), .data_out_clk_i(clk2), .data_out_count_o());

  // RX FIFO: clk2 -> pclk (input side is the loopback)
  adn_common_cdc_fifo #(.DATA_WIDTH(16), .FIFO_SIZE(2)) u_rx (
      .data_in_i(lb_data), .data_in_valid_i(lb_valid), .data_in_ready_o(lb_ready),
      .data_in_arst_ni(fifo_ok), .data_in_clk_i(clk2), .data_in_count_o(),
      .data_out_o(rd_data), .data_out_valid_o(rd_valid), .data_out_ready_i(pop),
      .data_out_arst_ni(fifo_ok), .data_out_clk_i(pclk), .data_out_count_o(count_in));
endmodule