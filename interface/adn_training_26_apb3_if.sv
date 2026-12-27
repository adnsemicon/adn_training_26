/*

### Purpose
The `adn_training_26_apb3_if` interface defines the AMBA APB3 bus signals, `master` and `slave` modports, and bus-functional verification tasks (`reset_bus`, `transfer`, `write`, `read`) for the `adn_training_26` APB3 slave design.

### Use Case
This interface connects the APB3 slave DUT (`adn_training_26_apb3_slave_top`) to the verification environment (`adn_training_26_apb3_slave_tb`), encapsulating APB3 SETUP/ACCESS handshake timing, wait-state (`pready`) sampling, and error (`pslverr`) reporting.

| REVISION | DATE       | AUTHOR        | DESCRIPTION     |
|----------|------------|---------------|-----------------|
| 0.1      | 2026-12-25 | shantanu-paul | Initial version |
| 1.0      | 2026-12-25 | shantanu-paul | Stable release  |

Author : shantanu-paul (shantanu.paul.ee@gmail.com)
This file is part of adnsemicon/adn_training_26
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/

interface adn_training_26_apb3_if #(
    parameter int ADDR_WIDTH = 2,  // APB address bus width
    parameter int DATA_WIDTH = 16  // APB data bus width
) (
    input logic pclk,    // APB clock
    input logic presetn  // Active-low APB reset
);

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic [ADDR_WIDTH-1:0] paddr;
  logic                  pwrite;
  logic                  psel;
  logic                  penable;
  logic [DATA_WIDTH-1:0] pwdata;
  logic [DATA_WIDTH-1:0] prdata;
  logic                  pready;
  logic                  pslverr;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // MODPORTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  modport master (
      output paddr,
      output pwrite,
      output psel,
      output penable,
      output pwdata,
      input  prdata,
      input  pready,
      input  pslverr
  );

  modport slave (
      input  paddr,
      input  pwrite,
      input  psel,
      input  penable,
      input  pwdata,
      output prdata,
      output pready,
      output pslverr
  );

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // METHODS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  task automatic reset_bus();
    paddr   <= '0;
    pwrite  <= 1'b0;
    psel    <= 1'b0;
    penable <= 1'b0;
    pwdata  <= '0;
  endtask

  task automatic transfer(
      input  logic                  write_en,
      input  logic [ADDR_WIDTH-1:0] addr,
      input  logic [DATA_WIDTH-1:0] wdata,
      output logic [DATA_WIDTH-1:0] rdata,
      output logic                  err
  );
    // SETUP phase
    @(posedge pclk);
    paddr   <= addr;
    pwdata  <= write_en ? wdata : '0;
    pwrite  <= write_en;
    psel    <= 1'b1;
    penable <= 1'b0;

    // ACCESS phase
    @(posedge pclk);
    penable <= 1'b1;

    // Sample response before deasserting APB control signals
    @(posedge pclk iff pready);
    rdata = prdata;
    err   = pslverr;

    psel    <= 1'b0;
    penable <= 1'b0;
    pwrite  <= 1'b0;
    paddr   <= '0;
    pwdata  <= '0;
  endtask

  task automatic write(
      input  logic [ADDR_WIDTH-1:0] addr,
      input  logic [DATA_WIDTH-1:0] data,
      output logic                  err
  );
    logic [DATA_WIDTH-1:0] unused_rdata;
    transfer(1'b1, addr, data, unused_rdata, err);
  endtask

  task automatic read(
      input  logic [ADDR_WIDTH-1:0] addr,
      output logic [DATA_WIDTH-1:0] data,
      output logic                  err
  );
    transfer(1'b0, addr, '0, data, err);
  endtask

endinterface
