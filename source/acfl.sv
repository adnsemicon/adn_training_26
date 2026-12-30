/*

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

module acfl (

    input logic arst2_ni,  // Asynchronous reset for clock domain 2, active low
    input logic clk2_i,    // Clock signal for clock domain 2

    input logic arst_ni,  // Asynchronous reset, active low
    input logic clk_i,    // Main clock signal

    input  logic        psel_i,     // Select signal
    input  logic        penable_i,  // Enable signal
    input  logic [ 1:0] paddr_i,    // Address bus (2-bit)
    input  logic        pwrite_i,   // Write enable signal
    input  logic [15:0] pwdata_i,   // Write data bus (16-bit)
    output logic        pready_o,   // Ready output signal
    output logic [15:0] prdata_o,   // Read data bus (16-bit)
    output logic        pslverr_o   // Slave error output signal
);

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic        req;  // Request generated from peripheral interface
  logic        en_q;  // Latched peripheral enable signal
  logic        flush;  // Flush control for FIFO domains

  logic [15:0] data_o;  // Output data bus (16-bit)
  logic        data_o_valid;  // Output data valid flag
  logic        data_o_ready;  // Output data ready flag
  logic [ 2:0] count_o;  // Output counter (3-bit)

  logic [15:0] data_m;  // Data bus passing through output FIFO (16-bit)
  logic        data_m_valid;  // Output FIFO data valid flag
  logic        data_m_ready;  // Output FIFO data ready flag

  logic [15:0] data_i;  // Input data bus (16-bit)
  logic        data_i_valid;  // Input data valid flag
  logic        data_i_ready;  // Input data ready flag
  logic [ 2:0] count_i;  // Input counter (3-bit)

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
      .data_in_i       (data_o),
      .data_in_valid_i (data_o_valid),
      .data_in_ready_o (data_o_ready),
      .data_in_arst_ni (arst_ni & ~flush),
      .data_in_clk_i   (clk_i),
      .data_in_count_o (count_o),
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
      .data_in_i       (data_m),
      .data_in_valid_i (data_m_valid),
      .data_in_ready_o (data_m_ready),
      .data_in_arst_ni (arst2_ni & ~flush),
      .data_in_clk_i   (clk2_i),
      .data_in_count_o (),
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
