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

    input logic arst_ni,   // Asynchronous reset, active low
    input logic clk_i,     // Main clock signal

    input  logic        psel_i,   // Peripheral select signal
    input  logic        penable_i, // Peripheral enable signal
    input  logic [ 1:0] paddr_i,  // Parameter: Address bus (2-bit)
    input  logic        pwrite_i, // Parameter: Write enable signal
    input  logic [15:0] pwdata_i, // Parameter: Write data bus (16-bit)
    output logic        pready_o, // Parameter: Ready output signal
    output logic [15:0] prdata_o, // Parameter: Read data bus (16-bit)
    output logic        pslverr_o // Parameter: Slave error output signal
);


  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic        req;           // Signal: Request generated from peripheral interface
  logic        en_q;          // Signal: Latched peripheral enable signal
  logic        flush;         // Signal: Flush control for FIFO domains

  logic [15:0] data_o;        // Signal: Output data bus (16-bit)
  logic        data_o_valid;  // Signal: Output data valid flag
  logic        data_o_ready;  // Signal: Output data ready flag
  logic [ 2:0] count_o;       // Signal: Output counter (3-bit)

  logic [15:0] data_m;        // Signal: Data bus passing through output FIFO (16-bit)
  logic        data_m_valid;  // Signal: Output FIFO data valid flag
  logic        data_m_ready;  // Signal: Output FIFO data ready flag

  logic [15:0] data_i;        // Signal: Input data bus (16-bit)
  logic        data_i_valid;  // Signal: Input data valid flag
  logic        data_i_ready;  // Signal: Input data ready flag
  logic [ 2:0] count_i;       // Signal: Input counter (3-bit)

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSIGNMENTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  always_comb req = psel_i & penable_i & ~en_q;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SUBMODULES
  //////////////////////////////////////////////////////////////////////////////////////////////////
  acfl_regif u_regif (
      .arst_ni(arst_ni),     // Instance: Register interface module
      .clk_i  (clk_i),       // Clock input for register interface
      .req_i  (req),         // Request input from peripheral interface
      .addr_i (paddr_i),     // Address input from peripheral interface
      .we_i   (pwrite_i),    // Write enable input from peripheral interface
      .wdata_i(pwdata_i),    // Write data input from peripheral interface
      .rdata_o(prdata_o),    // Read data output to peripheral interface
      .err_o  (pslverr_o),   // Error output to peripheral interface
      .do_o   (data_o),      // Data output to output FIFO
      .dov_o  (data_o_valid),// Data valid output to output FIFO
      .dor_i  (data_o_ready),// Data ready input from output FIFO
      .co_i   (count_o),     // Counter output from output FIFO
      .flush_o(flush),       // Flush output to FIFO controllers
      .di_i   (data_i),      // Data input from input FIFO
      .div_i  (data_i_valid),// Data valid input from input FIFO
      .dir_o  (data_i_ready),// Data ready output to input FIFO
      .ci_i   (count_i)      // Counter input from input FIFO
  );

  adn_common_cdc_fifo #(
      .DATA_WIDTH (16),   // Parameter: Data width of 16 bits
      .FIFO_SIZE  (2),    // Parameter: FIFO depth of 2 entries
      .SYNC_STAGES(2)   // Parameter: Number of synchronization stages (2)
  ) u_out_fifo (
      .data_in_i      (data_o),       // Data input from internal bus
      .data_in_valid_i(data_o_valid),// Data valid input signal
      .data_in_ready_o(data_o_ready),// Data ready output signal
      .data_in_arst_ni(arst_ni & ~flush), // Asynchronous reset, active low, affected by flush
      .data_in_clk_i  (clk_i),       // Clock input for output FIFO
      .data_in_count_o(count_o),   // Counter output reflecting FIFO state
      .data_out_o      (data_m),      // Data output to next stage
      .data_out_valid_o(data_m_valid),// Data valid output signal
      .data_out_ready_i(data_m_ready),// Data ready input from next stage
      .data_out_arst_ni(arst2_ni & ~flush), // Asynchronous reset for clock domain 2
      .data_out_clk_i  (clk2_i),       // Clock input for clock domain 2
      .data_out_count_o()            // Counter output (unused)
  );

  adn_common_cdc_fifo #(
      .DATA_WIDTH (16),   // Parameter: Data width of 16 bits
      .FIFO_SIZE  (2),    // Parameter: FIFO depth of 2 entries
      .SYNC_STAGES(2)   // Parameter: Number of synchronization stages (2)
  ) u_in_fifo (
      .data_in_i      (data_m),       // Data input from output FIFO
      .data_in_valid_i(data_m_valid),// Data valid input signal
      .data_in_ready_o(data_m_ready),// Data ready output signal
      .data_in_arst_ni(arst2_ni & ~flush), // Asynchronous reset, active low, affected by flush
      .data_in_clk_i  (clk2_i),       // Clock input for clock domain 2
      .data_in_count_o(),            // Counter output (unused)
      .data_out_o      (data_i),       // Data output to internal bus
      .data_out_valid_o(data_i_valid),// Data valid output signal
      .data_out_ready_i(data_i_ready),// Data ready input from internal bus
      .data_out_arst_ni(arst_ni & ~flush), // Asynchronous reset, active low
      .data_out_clk_i  (clk_i),       // Clock input for main clock domain
      .data_out_count_o(count_i)      // Counter input reflecting FIFO state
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
