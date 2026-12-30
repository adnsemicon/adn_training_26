/*

@nemotron, write the purpose of this module in markdown format here. This is already in multi-line comment, so don't add any additional comment syntax.

@nemotron, describe the use case of this module in markdown format here. This is already in multi-line comment, so don't add any additional comment syntax.

| REVISION | DATE       | AUTHOR          | DESCRIPTION                                            |
|----------|------------|-----------------|--------------------------------------------------------|
| 0.1      | 2026-12-30 | Foez Ahmed | Initial version                                        |
| 1.0      | 2026-12-30 | Foez Ahmed | Stable release                                         |

Author : Foez Ahmed (foez.official@gmail.com)
This file is part of adnsemicon/adn_training_26
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/

// @nemotron, add comments to the parameters, ports
module acfl (

    input logic arst2_ni,
    input logic clk2_i,

    input logic arst_ni,
    input logic clk_i,

    input  logic        psel_i,
    input  logic        penable_i,
    input  logic [ 1:0] paddr_i,
    input  logic        pwrite_i,
    input  logic [15:0] pwdata_i,
    output logic        pready_o,
    output logic [15:0] prdata_o,
    output logic        pslverr_o
);

  // @nemotron, add comments to the functional blocks, signals, and submodules

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic        req;
  logic        en_q;
  logic        flush;

  logic [15:0] data_o;
  logic        data_o_valid;
  logic        data_o_ready;
  logic [ 2:0] count_o;

  logic [15:0] data_m;
  logic        data_m_valid;
  logic        data_m_ready;

  logic [15:0] data_i;
  logic        data_i_valid;
  logic        data_i_ready;
  logic [ 2:0] count_i;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSIGNMENTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  always_comb req = psel_i & penable_i & ~en_q;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SUBMODULES
  //////////////////////////////////////////////////////////////////////////////////////////////////
  acfl_regif u_regif (
      .arst_ni(arst_ni),
      .clk_i  (clk_i),
      .req_i  (req),
      .addr_i (paddr_i),
      .we_i   (pwrite_i),
      .wdata_i(pwdata_i),
      .rdata_o(prdata_o),
      .err_o  (pslverr_o),
      .do_o   (data_o),
      .dov_o  (data_o_valid),
      .dor_i  (data_o_ready),
      .co_i   (count_o),
      .flush_o(flush),
      .di_i   (data_i),
      .div_i  (data_i_valid),
      .dir_o  (data_i_ready),
      .ci_i   (count_i)
  );

  adn_common_cdc_fifo #(
      .DATA_WIDTH (16),
      .FIFO_SIZE  (2),
      .SYNC_STAGES(2)
  ) u_out_fifo (
      .data_in_i      (data_o),
      .data_in_valid_i(data_o_valid),
      .data_in_ready_o(data_o_ready),
      .data_in_arst_ni(arst_ni & ~flush),
      .data_in_clk_i  (clk_i),
      .data_in_count_o(count_o),
      .data_out_o      (data_m),
      .data_out_valid_o(data_m_valid),
      .data_out_ready_i(data_m_ready),
      .data_out_arst_ni(arst2_ni & ~flush),
      .data_out_clk_i  (clk2_i),
      .data_out_count_o()
  );

  adn_common_cdc_fifo #(
      .DATA_WIDTH (16),
      .FIFO_SIZE  (2),
      .SYNC_STAGES(2)
  ) u_in_fifo (
      .data_in_i      (data_m),
      .data_in_valid_i(data_m_valid),
      .data_in_ready_o(data_m_ready),
      .data_in_arst_ni(arst2_ni & ~flush),
      .data_in_clk_i  (clk2_i),
      .data_in_count_o(),
      .data_out_o      (data_i),
      .data_out_valid_o(data_i_valid),
      .data_out_ready_i(data_i_ready),
      .data_out_arst_ni(arst_ni & ~flush),
      .data_out_clk_i  (clk_i),
      .data_out_count_o(count_i)
  );

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SEQUENTIALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  always_ff @(posedge clk_i or negedge arst_ni) begin
    if (~arst_ni) begin
      en_q <= '0;
    end else begin
      en_q <= penable_i;
    end
  end

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSERTIONS
  //////////////////////////////////////////////////////////////////////////////////////////////////

endmodule

