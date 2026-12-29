/*

### Purpose
This module implements an APB3-controlled asynchronous FIFO loopback system,
designed to transfer 16-bit data safely between two independent clock domains
(100 MHz and 133 MHz). It integrates two Clock Domain Crossing (CDC) FIFOs
using Gray-coded pointers and multi-stage synchronizers to ensure reliable
data transfer and minimize metastability risks.

### Use Case
The `adn_apb3_cdc_fifo_loopback` module provides an APB3 slave interface for
writing and reading data through an asynchronous FIFO loopback path. Data
written through the APB3 interface is stored in the output CDC FIFO, transferred
to the 133 MHz clock domain, looped back internally, and stored in the input
CDC FIFO before being read back through APB3. The design supports FIFO status
monitoring, programmable control, backpressure handling, and FIFO flushing.

| REVISION | DATE       | AUTHOR          | DESCRIPTION                  |
|----------|------------|-----------------|------------------------------|
| 0.1      | 2026-12-29 | Asadul Akther   | Initial version              |

Author : Asadul Akther (rafiasadul27@gmail.com)
This file is part of the ADN Semiconductors training project.
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/


module adn_apb3_cdc_fifo_loopback #(
    parameter int DATA_WIDTH=16,
    parameter int FIFO_SIZE=2,       // depth 4
    parameter int SYNC_STAGES=2
  )(
    input    logic pclk_i,
    input    logic preset_ni,
    input    logic psel_i,
    input    logic penable_i,
    input    logic pwrite_i,
    input    logic [1:0] paddr_i,       // word address: 0 CTRL, 1 STAT, 2 DOUT, 3 DIN
    input    logic [15:0] pwdata_i,
    output   logic [15:0] prdata_o,
    output   logic pready_o,
    output   logic pslverr_o,
    input    logic loop_clk_i
  );
  localparam logic [1:0] ADDR_CTRL=2'd0, ADDR_STAT=2'd1,
             ADDR_DOUT=2'd2, ADDR_DIN=2'd3;

  logic flush_reg, pclk_fifo_reset_n, loop_fifo_reset_n;
  logic apb_access, wr_ctrl, wr_dout, rd_din;
  logic [DATA_WIDTH-1:0] out_data, in_data;
  logic out_valid, out_ready, in_valid, in_ready;
  logic [FIFO_SIZE:0] count_out, count_in, unused0, unused1;
  logic [15:0] stat_value;

  assign apb_access=psel_i && penable_i;
  assign wr_ctrl=apb_access && pwrite_i && (paddr_i==ADDR_CTRL);
  assign wr_dout=apb_access && pwrite_i && (paddr_i==ADDR_DOUT);
  assign rd_din=apb_access && !pwrite_i && (paddr_i==ADDR_DIN);

  // APB waits if DOUT FIFO is full or DIN FIFO is empty.
  always_comb
  begin
    pready_o=1'b1;
    if (apb_access && pwrite_i && paddr_i==ADDR_DOUT)
      pready_o=out_ready;
    else if (apb_access && !pwrite_i && paddr_i==ADDR_DIN)
      pready_o=in_valid;
  end
  assign pslverr_o=1'b0;

  always_ff @(posedge pclk_i or negedge preset_ni)
  begin
    if (!preset_ni)
      flush_reg<=1'b0;
    else if (wr_ctrl && pready_o)
      flush_reg<=pwdata_i[0];
  end

  adn_apb3_reset_sync #(.STAGES(SYNC_STAGES)) u_pclk_reset (
                        .clk_i(pclk_i), .arst_ni(preset_ni && !flush_reg),
                        .srst_ni(pclk_fifo_reset_n)
                      );
  adn_apb3_reset_sync #(.STAGES(SYNC_STAGES)) u_loop_reset (
                        .clk_i(loop_clk_i), .arst_ni(preset_ni && !flush_reg),
                        .srst_ni(loop_fifo_reset_n)
                      );

  // APB DOUT write -> output FIFO, 100 MHz write / 133 MHz read.
  adn_common_cdc_fifo #(
                        .DATA_WIDTH(DATA_WIDTH), .FIFO_SIZE(FIFO_SIZE), .SYNC_STAGES(SYNC_STAGES)
                      ) u_output_fifo (
                        .data_in_i(pwdata_i[DATA_WIDTH-1:0]),
                        .data_in_valid_i(wr_dout), .data_in_ready_o(out_ready),
                        .data_in_arst_ni(pclk_fifo_reset_n), .data_in_clk_i(pclk_i),
                        .data_in_count_o(count_out),
                        .data_out_o(out_data), .data_out_valid_o(out_valid),
                        .data_out_ready_i(in_ready), .data_out_arst_ni(loop_fifo_reset_n),
                        .data_out_clk_i(loop_clk_i), .data_out_count_o(unused0)
                      );

  // Loopback writes input FIFO, 133 MHz write / 100 MHz read.
  adn_common_cdc_fifo #(
                        .DATA_WIDTH(DATA_WIDTH), .FIFO_SIZE(FIFO_SIZE), .SYNC_STAGES(SYNC_STAGES)
                      ) u_input_fifo (
                        .data_in_i(out_data), .data_in_valid_i(out_valid),
                        .data_in_ready_o(in_ready), .data_in_arst_ni(loop_fifo_reset_n),
                        .data_in_clk_i(loop_clk_i), .data_in_count_o(unused1),
                        .data_out_o(in_data), .data_out_valid_o(in_valid),
                        .data_out_ready_i(rd_din), .data_out_arst_ni(pclk_fifo_reset_n),
                        .data_out_clk_i(pclk_i), .data_out_count_o(count_in)
                      );

  always_comb
  begin
    stat_value=16'h0000;
    stat_value[6:4]=count_out;
    stat_value[9:7]=count_in;
    stat_value[3:0]={1'b0,count_out}+{1'b0,count_in};
  end

  always_comb
  begin
    prdata_o=16'h0000;
    if (apb_access && !pwrite_i)
    begin
      case (paddr_i)
        ADDR_CTRL:
          prdata_o={15'h0000,flush_reg};
        ADDR_STAT:
          prdata_o=stat_value;
        ADDR_DIN :
          prdata_o=in_data;
        default  :
          prdata_o=16'h0000;
      endcase
    end
  end
endmodule

module adn_apb3_reset_sync #(parameter int STAGES=2)(
    input logic clk_i,
    input logic arst_ni,
    output logic srst_ni
  );
  (* ASYNC_REG="TRUE" *) logic [STAGES-1:0] sync_ff;
  always_ff @(posedge clk_i or negedge arst_ni)
  begin
    if (!arst_ni)
      sync_ff<='0;
    else
      sync_ff<={sync_ff[STAGES-2:0],1'b1};
  end
  assign srst_ni=sync_ff[STAGES-1];
endmodule
