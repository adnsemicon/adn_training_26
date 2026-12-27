/*

### Purpose
The `adn_training_26_apb3_reg_if` module implements the APB3 slave register interface in the 100 MHz clock domain. It decodes accesses to the `CTRL`, `STAT`, `DOUT`, and `DIN` registers, translates them into valid/ready handshakes for the outbound and inbound CDC FIFOs, reports FIFO occupancy counts, and drives the level-sensitive flush control signal.

### Use Case
This module is instantiated inside `adn_training_26_apb3_slave_top` to bridge a standard APB3 bus master to asynchronous CDC FIFO queues. It stalls the APB master via `pready` on full `DOUT` writes or empty `DIN` reads, flags illegal accesses (`STAT`/`DIN` writes or `DOUT` reads) via `pslverr`, and allows software control of FIFO flush through `CTRL[0]`.

| REVISION | DATE       | AUTHOR        | DESCRIPTION     |
|----------|------------|---------------|-----------------|
| 0.1      | 2026-12-25 | shantanu-paul | Initial version |

Author : shantanu-paul (shantanu.paul.ee@gmail.com)
This file is part of adnsemicon/adn_training_26
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/

module adn_training_26_apb3_reg_if #(
    parameter int ADDR_WIDTH,  // APB address bus width
    parameter int DATA_WIDTH,  // APB data bus width
    parameter int FIFO_SIZE    // Log2 of the CDC FIFO depth
) (
    // APB3 Slave Interface (100 MHz Domain)
    input  logic                  pclk,         // APB clock
    input  logic                  presetn,      // Active-low APB reset
    input  logic [ADDR_WIDTH-1:0] paddr,        // APB address bus
    input  logic                  pwrite,       // APB write strobe
    input  logic                  psel,         // APB slave select
    input  logic                  penable,      // APB enable phase indicator
    input  logic [DATA_WIDTH-1:0] pwdata,       // APB write data bus
    output logic [DATA_WIDTH-1:0] prdata,       // APB read data bus
    output logic                  pready,       // APB ready / wait-state signal
    output logic                  pslverr,      // APB slave error response

    // Output CDC FIFO Write Interface (100 MHz Domain)
    output logic [DATA_WIDTH-1:0] out_data_o,   // Write data to output CDC FIFO
    output logic                  out_valid_o,  // Write valid to output CDC FIFO
    input  logic                  out_ready_i,  // Write ready from output CDC FIFO
    input  logic [FIFO_SIZE:0]    out_count_i,  // Output CDC FIFO occupancy count

    // Input CDC FIFO Read Interface (100 MHz Domain)
    input  logic [DATA_WIDTH-1:0] in_data_i,    // Read data from input CDC FIFO
    input  logic                  in_valid_i,   // Read valid from input CDC FIFO
    output logic                  in_ready_o,   // Read ready to input CDC FIFO
    input  logic [FIFO_SIZE:0]    in_count_i,   // Input CDC FIFO occupancy count

    // Flush Control Output (100 MHz Domain)
    output logic                  flush_o       // Level-sensitive FIFO flush control
);

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // LOCALPARAMS GENERATED
  //////////////////////////////////////////////////////////////////////////////////////////////////

  localparam logic [ADDR_WIDTH-1:0] ADDR_CTRL = ADDR_WIDTH'(0);
  localparam logic [ADDR_WIDTH-1:0] ADDR_STAT = ADDR_WIDTH'(1);
  localparam logic [ADDR_WIDTH-1:0] ADDR_DOUT = ADDR_WIDTH'(2);
  localparam logic [ADDR_WIDTH-1:0] ADDR_DIN  = ADDR_WIDTH'(3);

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic                 wr;
  logic                 rd;
  logic [FIFO_SIZE+1:0] total_count;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSIGNMENTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  assign wr = psel && penable &&  pwrite;
  assign rd = psel && penable && !pwrite;

  assign out_data_o  = pwdata;
  assign out_valid_o = wr && (paddr == ADDR_DOUT);
  assign in_ready_o  = rd && (paddr == ADDR_DIN);

  // Stall on full DOUT write or empty DIN read
  assign pready = !((out_valid_o && !out_ready_i) || (in_ready_o && !in_valid_i));

  // Flag illegal write to STAT/DIN or read from DOUT
  assign pslverr = (wr && (paddr == ADDR_STAT || paddr == ADDR_DIN)) ||
                   (rd && (paddr == ADDR_DOUT));

  assign total_count = {1'b0, in_count_i} + {1'b0, out_count_i};

  always_comb begin
    case (paddr)
      ADDR_CTRL: prdata = DATA_WIDTH'(flush_o);
      ADDR_STAT: prdata = DATA_WIDTH'({in_count_i, out_count_i, total_count});
      ADDR_DIN:  prdata = in_data_i;
      default:   prdata = '0;
    endcase
  end

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SEQUENTIALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  // CTRL register: [0] FLUSH (level-sensitive, [DATA_WIDTH-1:1] WARL)
  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn)
      flush_o <= 1'b0;
    else if (wr && (paddr == ADDR_CTRL))
      flush_o <= pwdata[0];
    else
      flush_o <= flush_o;
  end

endmodule
