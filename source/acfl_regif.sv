/*

The `acfl_regif` module is a register interface for the ACFL (Adaptive Clock Frequency Lock) block. It provides a standardized interface for reading and writing configuration and status registers, facilitating control and monitoring of the clock generation and locking mechanisms within the design. This module acts as the bridge between the system bus and the ACFL functional blocks, ensuring proper synchronization and data transfer.

The `acfl_regif` module is used to provide a register-level interface for the ACFL (Adaptive Clock Frequency Lock) hardware block. Its primary use case is to allow system software or a debug master to configure the ACFL parameters (such as reset control and count values) and to read back status and current configuration data. It supports operations like resetting the ACFL state, initiating clock frequency adjustments, and reporting error conditions or current count values, enabling runtime control and verification of the clock locking process.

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

// Comments added to parameters and ports
module acfl_regif #(
) (
    // Parameter comments
    // Port comments
    input logic arst_ni,      // Active low asynchronous reset input
    input logic clk_i,        // Clock input signal

    input  logic        req_i,  // Request signal indicating a valid bus transaction
    input  logic [ 1:0] addr_i, // Address bus to select register offset
    input  logic        we_i,   // Write enable signal, high to write to register
    input  logic [15:0] wdata_i, // Write data bus carrying the value to be stored
    output logic [15:0] rdata_o, // Read data bus returning the register contents
    output logic        err_o,  // Error flag output, asserted on illegal access or fault

    output logic flush_o,     // Output flag to flush the ACFL state or FIFO

    output logic [15:0] do_o, // Data output bus, typically passed through from write data
    output logic        dov_o, // Data output valid flag indicating do_o is valid
    input  logic        dor_i,  // Data output ready input, handshaking signal
    input  logic [ 2:0] co_i,  // Count input value used for counter configuration

    input  logic [15:0] di_i, // Data input bus carrying external data value
    input  logic        div_i,  // Divider control input, when high enables division
    output logic        dir_o,  // Divider reset output flag
    input  logic [ 2:0] ci_i   // Count input value for counter logic
);

  // Comments added to functional blocks, signals, and submodules
  //////////////////////////////////////////////////////////////////////////////////////////////////
  // LOCALPARAMS GENERATED
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // TYPEDEFS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  // logic ctrl_q;   // Control register holding the current state/flag
  logic ctrl_en;    // Control enable signal, triggers state update on clock edge

  logic [3:0] count; // Local counter register, typically reflects co_i + ci_i value

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSIGNMENTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  always_comb begin
    case ({
      we_i, addr_i
    })
      'b000, 'b001, 'b100: err_o = '0;
      'b011:               err_o = ~div_i;
      'b110:               err_o = ~dor_i;
      default:             err_o = '1;
    endcase
  end

  always_comb count = co_i + ci_i;

  always_comb flush_o = ctrl_q;

  always_comb begin
    case (addr_i)
      'd0:     rdata_o = {'0, ctrl_q};
      'd1:     rdata_o = {'0, ci_i, co_i, count};
      'd2:     rdata_o = wdata_i;
      default: rdata_o = di_i;
    endcase
  end

  always_comb begin
    ctrl_en = '0;
    dir_o   = '0;
    dov_o   = '0;
    case (addr_i)
      'd0: ctrl_en = req_i & we_i;
      'd3: dir_o = req_i & ~we_i;
      'd2: dov_o = req_i & we_i;
      default: begin
      end
    endcase
  end

  always_comb do_o = wdata_i;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SUBMODULES
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SEQUENTIALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  always_ff @(posedge clk_i or negedge arst_ni) begin
    if (~arst_ni) begin
      ctrl_q <= '0;
    end else if (ctrl_en) begin
      ctrl_q <= wdata_i[0];
    end
  end

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // INITIAL CHECKS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // METHODS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSERTIONS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // INITIAL CHECKS
  //////////////////////////////////////////////////////////////////////////////////////////////////

endmodule
