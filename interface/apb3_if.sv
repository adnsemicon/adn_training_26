/*

APB3 interface for `apb3_slave_top`: bus signals, master/slave modports and
bus-functional tasks (reset_bus, transfer, write, read).

| REVISION | DATE       | AUTHOR               | DESCRIPTION     |
|----------|------------|----------------------|-----------------|
| 0.1      | 2026-12-27 | Ashiqur Rahman Anik  | Initial version |

Author : Ashiqur Rahman Anik

*/

`timescale 1ns/1ps

interface apb3_if #(
    parameter int ADDR_WIDTH = 2,  // APB address bus width
    parameter int DATA_WIDTH = 16  // APB data bus width
) (
    input logic pclk,    // APB clock
    input logic presetn  // Active-low APB reset
);

  localparam int TIMEOUT = 100;  // Maximum wait cycles before the test is failed

  logic [ADDR_WIDTH-1:0] paddr;
  logic                  pwrite;
  logic                  psel;
  logic                  penable;
  logic [DATA_WIDTH-1:0] pwdata;
  logic [DATA_WIDTH-1:0] prdata;
  logic                  pready;
  logic                  pslverr;

  int  wait_cycles;     // Wait states seen in the last transfer
  time last_done = 0;   // Completion time of the last transfer

  modport master(
      output paddr, pwrite, psel, penable, pwdata,
      input  prdata, pready, pslverr
  );

  modport slave(
      input  paddr, pwrite, psel, penable, pwdata,
      output prdata, pready, pslverr
  );

  task automatic reset_bus();
    paddr   <= '0;
    pwrite  <= 1'b0;
    psel    <= 1'b0;
    penable <= 1'b0;
    pwdata  <= '0;
  endtask

  // Consecutive calls (no delay between them) produce back-to-back transfers
  task automatic transfer(
      input  logic                  write_en,
      input  logic [ADDR_WIDTH-1:0] addr,
      input  logic [DATA_WIDTH-1:0] wdata,
      output logic [DATA_WIDTH-1:0] rdata,
      output logic                  err
  );
    // All signals change on the falling edge; the DUT samples on the rising edge.
    // This keeps the testbench free of simulator race conditions.
    if ($time != last_done) @(negedge pclk);

    // SETUP phase
    paddr   <= addr;
    pwdata  <= write_en ? wdata : '0;
    pwrite  <= write_en;
    psel    <= 1'b1;
    penable <= 1'b0;

    // ACCESS phase
    @(negedge pclk);
    penable <= 1'b1;

    // Wait for pready, counting wait states
    wait_cycles = 0;
    #1;
    while (!pready) begin
      wait_cycles++;
      if (wait_cycles > TIMEOUT) $fatal(1, "APB timeout: addr=%0h write=%0b", addr, write_en);
      @(negedge pclk);
      #1;
    end
    rdata = prdata;
    err   = pslverr;

    // The rising edge in between completes the transfer
    @(negedge pclk);
    last_done = $time;
    psel    <= 1'b0;
    penable <= 1'b0;
  endtask

  // Drive SETUP and ACCESS but do not wait for pready.
  // Used to hold the bus in a wait state; end it with reset_bus() during reset.
  task automatic start_transfer(
      input logic                  write_en,
      input logic [ADDR_WIDTH-1:0] addr,
      input logic [DATA_WIDTH-1:0] wdata
  );
    @(negedge pclk);
    paddr   <= addr;
    pwdata  <= write_en ? wdata : '0;
    pwrite  <= write_en;
    psel    <= 1'b1;
    penable <= 1'b0;
    @(negedge pclk);
    penable <= 1'b1;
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
