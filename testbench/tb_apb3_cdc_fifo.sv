/*
 * Module: tb_apb3_cdc_fifo
 * Author: Syeda Nura Nabiah
 * Brief: Linear testbench that acts as the APB3 master for apb3_cdc_top.
 * Details: Writes and reads the registers and checks loopback data, errors and flush.
 */





`timescale 1ns/1ps
`include "apb3_regs.svh"

module tb_apb3_cdc_fifo;
  logic pclk = 0, clk2 = 0, presetn = 0, rst2_n = 0;
  int errors = 0;
  logic [15:0] d;
  logic err;

  always #5     pclk = ~pclk;  // 100 MHz
  always #15.15 clk2 = ~clk2;  // 33 MHz

  apb3_if apb (.pclk(pclk), .presetn(presetn));

  apb3_cdc_fifo_top dut (
      .pclk, .presetn, .clk2, .rst2_n,
      .psel(apb.psel), .penable(apb.penable), .pwrite(apb.pwrite), .paddr(apb.paddr),
      .pwdata(apb.pwdata), .prdata(apb.prdata), .pready(apb.pready), .pslverr(apb.pslverr));

  // Loopback data must hold while valid && !ready
  a_lb_stable: assert property (@(posedge clk2) disable iff (!dut.fifo_ok)
    (dut.lb_valid && !dut.lb_ready) |=> $stable(dut.lb_data))
    else $error("loopback data changed while stalled");

  // Drive on negedge, DUT samples on posedge: no race
  task automatic xfer(input logic wr, input logic [1:0] addr, input logic [15:0] wdata);
    @(negedge pclk);  // setup phase
    apb.psel = 1; apb.penable = 0; apb.pwrite = wr; apb.paddr = addr; apb.pwdata = wdata;
    @(negedge pclk);  // access phase
    apb.penable = 1;
    #1 d = apb.prdata; err = apb.pslverr;
    @(negedge pclk);
    apb.psel = 0; apb.penable = 0;
  endtask

  task automatic check(input string name, input logic [15:0] got, input logic [15:0] exp);
    if (got !== exp) begin errors++; $display("FAIL %s: got %h, expected %h", name, got, exp); end
    else $display("PASS %s", name);
  endtask

  task automatic settle(); repeat (60) @(posedge pclk); endtask

  initial begin
    $dumpfile("tb_apb3_cdc_fifo.vcd");
    $dumpvars(0, tb_apb3_cdc_fifo);
  end

  initial begin
    apb.psel = 0; apb.penable = 0; apb.pwrite = 0; apb.paddr = 0; apb.pwdata = 0;
    repeat (10) @(posedge pclk);
    presetn = 1; rst2_n = 1;
    settle();

    xfer(0, `REG_STAT, 0); check("stat after reset", d, 16'h0000);

    for (int i = 0; i < 4; i++) xfer(1, `REG_DOUT, 16'hA000 + 16'(i));
    settle();
    for (int i = 4; i < 8; i++) xfer(1, `REG_DOUT, 16'hA000 + 16'(i));
    settle();
    xfer(0, `REG_STAT, 0); check("stat full", d, 16'h0248);
    xfer(1, `REG_DOUT, 16'hDEAD); check("write when full", {15'b0, err}, 16'h1);

    for (int i = 0; i < 8; i++) begin
      xfer(0, `REG_DIN, 0); check($sformatf("data %0d", i), d, 16'hA000 + 16'(i));
      settle();
    end
    xfer(0, `REG_DIN, 0); check("read when empty", {15'b0, err}, 16'h1);

    xfer(1, `REG_DOUT, 16'h1111); xfer(1, `REG_DOUT, 16'h2222);
    settle();
    xfer(1, `REG_CTRL, 16'hFFFF);
    xfer(0, `REG_CTRL, 0); check("ctrl WARL", d, 16'h0001);
    xfer(0, `REG_STAT, 0); check("stat during flush", d, 16'h0000);
    xfer(1, `REG_DOUT, 16'h3333); check("write during flush", {15'b0, err}, 16'h1);
    xfer(1, `REG_CTRL, 16'h0000);
    settle();

    xfer(1, `REG_STAT, 16'hFFFF);
    xfer(0, `REG_STAT, 0); check("stat read only", d, 16'h0000);
    xfer(1, `REG_DOUT, 16'h1234);
    settle();
    xfer(0, `REG_DIN, 0); check("data after flush", d, 16'h1234);

    if (errors == 0) $display("ALL TESTS PASSED");
    else $display("%0d TEST(S) FAILED", errors);
    $finish;
  end


endmodule