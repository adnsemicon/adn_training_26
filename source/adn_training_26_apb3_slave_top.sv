/*

### Purpose
The `adn_training_26_apb3_slave_top` module is the top-level APB3 slave wrapper providing a dual-clock CDC FIFO loopback path between the 100 MHz APB bus domain and the 133 MHz loopback domain. It integrates the register interface, flush synchronizer, and two `adn_common_cdc_fifo` instances.

### Use Case
This module is used to verify and demonstrate APB3-to-CDC-FIFO integration using shared `adn_common` primitives (`adn_common_synchronizer` and `adn_common_cdc_fifo`). Writes to `DOUT` cross from `pclk` into `clk_133`, loop directly back into the inbound FIFO, and are read back through `DIN` in the `pclk` domain.

| REVISION | DATE       | AUTHOR        | DESCRIPTION     |
|----------|------------|---------------|-----------------|
| 0.1      | 2026-12-25 | shantanu-paul | Initial version |

Author : shantanu-paul (shantanu.paul.ee@gmail.com)
This file is part of adnsemicon/adn_training_26
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/

module adn_training_26_apb3_slave_top #(
    parameter int ADDR_WIDTH,  // APB address bus width
    parameter int DATA_WIDTH,  // APB data bus width
    parameter int FIFO_SIZE,   // Log2 of the CDC FIFO depth
    parameter int SYNC_STAGES  // Number of CDC synchronizer stages
) (
    input  logic                  pclk,       // APB domain clock (100 MHz)
    input  logic                  presetn,    // APB domain active-low reset
    input  logic [ADDR_WIDTH-1:0] paddr,      // APB address bus
    input  logic                  pwrite,     // APB write strobe
    input  logic                  psel,       // APB slave select
    input  logic                  penable,    // APB enable phase indicator
    input  logic [DATA_WIDTH-1:0] pwdata,     // APB write data bus
    output logic [DATA_WIDTH-1:0] prdata,     // APB read data bus
    output logic                  pready,     // APB ready / wait-state signal
    output logic                  pslverr,    // APB slave error response

    input  logic                  clk_133,    // Loopback domain clock (133 MHz)
    input  logic                  rst_133_n   // Loopback domain active-low reset
);

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic                  flush_100;
  logic                  flush_133;
  logic                  fifo_arst_100_n;
  logic                  fifo_arst_133_n;

  logic [DATA_WIDTH-1:0] out_data;
  logic [DATA_WIDTH-1:0] in_data;
  logic                  out_valid;
  logic                  out_ready;
  logic                  in_valid;
  logic                  in_ready;
  logic [FIFO_SIZE:0]    out_count;
  logic [FIFO_SIZE:0]    in_count;

  logic [DATA_WIDTH-1:0] lb_data;
  logic                  lb_valid;
  logic                  lb_ready;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSIGNMENTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  assign fifo_arst_100_n = presetn   & ~flush_100;
  assign fifo_arst_133_n = rst_133_n & ~flush_133;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SUBMODULES
  //////////////////////////////////////////////////////////////////////////////////////////////////

  adn_common_synchronizer #(
      .WIDTH  (1),
      .STAGES (SYNC_STAGES)
  ) u_sync_flush (
      .clk_i   (clk_133),
      .arst_ni (rst_133_n),
      .en_i    (1'b1),
      .data_i  (flush_100),
      .data_o  (flush_133)
  );

  adn_training_26_apb3_reg_if #(
      .ADDR_WIDTH (ADDR_WIDTH),
      .DATA_WIDTH (DATA_WIDTH),
      .FIFO_SIZE  (FIFO_SIZE)
  ) u_reg_if (
      .pclk        (pclk),        .presetn     (presetn),
      .paddr       (paddr),       .pwrite      (pwrite),
      .psel        (psel),        .penable     (penable),
      .pwdata      (pwdata),      .prdata      (prdata),
      .pready      (pready),      .pslverr     (pslverr),
      .out_data_o  (out_data),    .out_valid_o (out_valid),
      .out_ready_i (out_ready),   .out_count_i (out_count),
      .in_data_i   (in_data),     .in_valid_i  (in_valid),
      .in_ready_o  (in_ready),    .in_count_i  (in_count),
      .flush_o     (flush_100)
  );

  // Wired directly without external ready/reset gating so native
  // adn_common_cdc_fifo reset behavior (common_arst_n, ready=1) is preserved
  adn_common_cdc_fifo #(
      .DATA_WIDTH  (DATA_WIDTH),
      .FIFO_SIZE   (FIFO_SIZE),
      .SYNC_STAGES (SYNC_STAGES)
  ) u_fifo_out (
      .data_in_clk_i    (pclk),     .data_in_arst_ni  (fifo_arst_100_n),
      .data_in_i        (out_data), .data_in_valid_i  (out_valid),
      .data_in_ready_o  (out_ready),.data_in_count_o  (out_count),
      .data_out_clk_i   (clk_133),  .data_out_arst_ni (fifo_arst_133_n),
      .data_out_o       (lb_data),  .data_out_valid_o (lb_valid),
      .data_out_ready_i (lb_ready), .data_out_count_o ()
  );

  adn_common_cdc_fifo #(
      .DATA_WIDTH  (DATA_WIDTH),
      .FIFO_SIZE   (FIFO_SIZE),
      .SYNC_STAGES (SYNC_STAGES)
  ) u_fifo_in (
      .data_in_clk_i    (clk_133),  .data_in_arst_ni  (fifo_arst_133_n),
      .data_in_i        (lb_data),  .data_in_valid_i  (lb_valid),
      .data_in_ready_o  (lb_ready), .data_in_count_o  (),
      .data_out_clk_i   (pclk),     .data_out_arst_ni (fifo_arst_100_n),
      .data_out_o       (in_data),  .data_out_valid_o (in_valid),
      .data_out_ready_i (in_ready), .data_out_count_o (in_count)
  );

endmodule
