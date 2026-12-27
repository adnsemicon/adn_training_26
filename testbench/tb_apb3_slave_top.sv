/*

System-level APB3 slave testbench for `apb3_slave_top`.

| TEST NAME     | DESCRIPTION                                        |
|---------------|----------------------------------------------------|
| tc1           | Reset defaults for CTRL and STAT                   |
| tc2           | CTRL reserved bits read 0, write error on STAT     |
| tc3           | RO/WO access violations return PSLVERR             |
| tc4           | Single-word CDC loopback                           |
| tc5           | 4-word back-to-back CDC loopback                   |
| tc6           | Read and write wait states (PREADY=0)              |
| tc7           | Level-sensitive FLUSH (CTRL[0]) and recovery       |
| tc8           | Full and empty occupancy of both FIFOs             |
| tc9           | Reset during operation                             |
| tc10          | Flush during transfer                              |
| all (default) | Runs tc1-tc10                                      |

Select a test with +TEST=tc4

| REVISION | DATE       | AUTHOR               | DESCRIPTION     |
|----------|------------|----------------------|-----------------|
| 0.1      | 2026-12-27 | Ashiqur Rahman Anik  | Initial version |
| 0.2      | 2026-12-27 | Ashiqur Rahman Anik  | Add tc8-tc10    |

Author : Ashiqur Rahman Anik

*/

`timescale 1ns/1ps

module tb_apb3_slave_top;

  localparam int ADDR_WIDTH      = 2;
  localparam int DATA_WIDTH      = 16;
  localparam int FIFO_ADDR_WIDTH = 2;

  localparam logic [ADDR_WIDTH-1:0] ADDR_CTRL = 2'h0;
  localparam logic [ADDR_WIDTH-1:0] ADDR_STAT = 2'h1;
  localparam logic [ADDR_WIDTH-1:0] ADDR_DOUT = 2'h2;
  localparam logic [ADDR_WIDTH-1:0] ADDR_DIN  = 2'h3;

  logic pclk = 1'b0;
  logic loop_clk = 1'b0;
  logic presetn = 1'b1;

  int    errors = 0;
  string test;

  apb3_if #(ADDR_WIDTH, DATA_WIDTH) apb_if (
      .pclk    (pclk),
      .presetn (presetn)
  );

  apb3_slave_top #(DATA_WIDTH, ADDR_WIDTH, FIFO_ADDR_WIDTH) dut (
      .PCLK       (pclk),
      .PRESETn    (presetn),
      .loop_clk_i (loop_clk),
      .PADDR      (apb_if.paddr),
      .PSEL       (apb_if.psel),
      .PENABLE    (apb_if.penable),
      .PWRITE     (apb_if.pwrite),
      .PWDATA     (apb_if.pwdata),
      .PRDATA     (apb_if.prdata),
      .PREADY     (apb_if.pready),
      .PSLVERR    (apb_if.pslverr)
  );

  // 100 MHz pclk, 133.33 MHz loop_clk
  always #5.0 pclk = ~pclk;
  always #3.75 loop_clk = ~loop_clk;

  task automatic apply_reset();
    apb_if.reset_bus();
    #1 presetn = 1'b0;
    #30 presetn = 1'b1;
  endtask

  task automatic wait_pclk(input int n);
    repeat (n) @(posedge pclk);
  endtask

  task automatic check(input string name, input logic [DATA_WIDTH-1:0] got,
                       input logic [DATA_WIDTH-1:0] exp);
    if (got !== exp) begin
      errors++;
      $display("  FAIL %s: got 0x%04h, expected 0x%04h", name, got, exp);
    end
  endtask

  // Write and check the error response
  task automatic wr(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data,
                    input logic exp_err = 1'b0);
    logic err;
    apb_if.write(addr, data, err);
    check($sformatf("write err addr %0h", addr), DATA_WIDTH'(err), DATA_WIDTH'(exp_err));
  endtask

  // Read and check data and error response
  task automatic rd(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] exp,
                    input logic exp_err = 1'b0);
    logic [DATA_WIDTH-1:0] data;
    logic                  err;
    apb_if.read(addr, data, err);
    check($sformatf("read err addr %0h", addr), DATA_WIDTH'(err), DATA_WIDTH'(exp_err));
    if (!exp_err) check($sformatf("read data addr %0h", addr), data, exp);
  endtask

  // Reset defaults for CTRL and STAT
  task automatic tc1();
    $display("tc1: reset defaults");
    rd(ADDR_CTRL, 16'h0000);
    rd(ADDR_STAT, 16'h0000);
  endtask

  // CTRL reserved bits read 0, STAT is read only
  task automatic tc2();
    $display("tc2: CTRL and STAT access");
    wr(ADDR_CTRL, 16'hFFFE);
    rd(ADDR_CTRL, 16'h0000);
    wr(ADDR_CTRL, 16'h0001);
    rd(ADDR_CTRL, 16'h0001);
    wr(ADDR_CTRL, 16'h0000);
    wr(ADDR_STAT, 16'hFFFF, 1'b1);
    wait_pclk(10);
  endtask

  // RO/WO access violations
  task automatic tc3();
    $display("tc3: access violations");
    rd(ADDR_DOUT, 16'h0000, 1'b1);
    wr(ADDR_DIN, 16'h1234, 1'b1);
    wr(ADDR_STAT, 16'h1234, 1'b1);
    rd(ADDR_STAT, 16'h0000);
  endtask

  // Single-word loopback
  task automatic tc4();
    $display("tc4: single-word loopback");
    wr(ADDR_DOUT, 16'hA5A5);
    rd(ADDR_DIN, 16'hA5A5);
    wait_pclk(10);
    rd(ADDR_STAT, 16'h0000);  // nothing left behind
  endtask

  // 4-word burst, back-to-back writes then back-to-back reads
  task automatic tc5();
    $display("tc5: 4-word back-to-back loopback");
    for (int i = 0; i < 4; i++) wr(ADDR_DOUT, 16'h1000 + 16'(i));
    for (int i = 0; i < 4; i++) rd(ADDR_DIN, 16'h1000 + 16'(i));
    wait_pclk(10);
    rd(ADDR_STAT, 16'h0000);  // nothing left behind
  endtask

  // Wait states on an empty DIN read and on a full DOUT write
  task automatic tc6();
    $display("tc6: wait states");

    // Read wait: the word is still crossing the two FIFOs
    wr(ADDR_DOUT, 16'hBEEF);
    rd(ADDR_DIN, 16'hBEEF);
    check("read had wait states", 16'(apb_if.wait_cycles > 0), 16'h1);
    $display("  read wait cycles  = %0d", apb_if.wait_cycles);

    // Write wait: fill both FIFOs (8 words), free one, write again at once
    for (int i = 0; i < 8; i++) wr(ADDR_DOUT, 16'h2000 + 16'(i));
    wait_pclk(10);
    rd(ADDR_DIN, 16'h2000);
    wr(ADDR_DOUT, 16'h2008);
    check("write had wait states", 16'(apb_if.wait_cycles > 0), 16'h1);
    $display("  write wait cycles = %0d", apb_if.wait_cycles);

    for (int i = 1; i < 9; i++) rd(ADDR_DIN, 16'h2000 + 16'(i));
    wait_pclk(10);
    rd(ADDR_STAT, 16'h0000);  // nothing left behind
  endtask

  // Flush while data is stored, then check recovery
  task automatic tc7();
    $display("tc7: flush and recovery");
    wr(ADDR_DOUT, 16'h1111);
    wr(ADDR_DOUT, 16'h2222);
    wait_pclk(10);
    rd(ADDR_STAT, 16'h0102);  // in = 2, out = 0, total = 2

    wr(ADDR_CTRL, 16'h0001);
    wait_pclk(10);
    wr(ADDR_DOUT, 16'h3333, 1'b1);
    rd(ADDR_DIN, 16'h0000, 1'b1);

    wr(ADDR_CTRL, 16'h0000);
    wait_pclk(10);
    rd(ADDR_STAT, 16'h0000);
    wr(ADDR_DOUT, 16'h4444);
    rd(ADDR_DIN, 16'h4444);
  endtask


  // Full and empty occupancy of both FIFOs
  task automatic tc8();
    $display("tc8: full and empty occupancy");
    rd(ADDR_STAT, 16'h0000);  // empty

    for (int i = 0; i < 8; i++) wr(ADDR_DOUT, 16'h3000 + 16'(i));
    wait_pclk(10);
    rd(ADDR_STAT, 16'h0248);  // full: in = 4, out = 4, total = 8

    // A 9th write must be held off
    apb_if.start_transfer(1'b1, ADDR_DOUT, 16'hDEAD);
    repeat (20) begin
      @(negedge pclk);
      check("full: PREADY low", 16'(apb_if.pready), 16'h0);
    end

    // The master cannot abandon a transfer, so reset to release the bus
    apply_reset();
    wait_pclk(2);
    rd(ADDR_STAT, 16'h0000);

    // A read from an empty FIFO must be held off
    apb_if.start_transfer(1'b0, ADDR_DIN, '0);
    repeat (20) begin
      @(negedge pclk);
      check("empty: PREADY low", 16'(apb_if.pready), 16'h0);
    end
    apply_reset();
    wait_pclk(2);
  endtask

  // Reset while words are still crossing between the clock domains
  task automatic tc9();
    $display("tc9: reset during operation");
    for (int d = 0; d < 8; d++) begin
      wr(ADDR_DOUT, 16'h4000);
      wr(ADDR_DOUT, 16'h4001);
      wr(ADDR_DOUT, 16'h4002);
      #(d * 3);  // move the reset point
      apply_reset();
      wait_pclk(2);
      rd(ADDR_CTRL, 16'h0000);
      rd(ADDR_STAT, 16'h0000);
      wr(ADDR_DOUT, 16'h5000 + 16'(d));
      rd(ADDR_DIN, 16'h5000 + 16'(d));
    end
  endtask

  // Flush while words are moving from the output FIFO to the input FIFO
  task automatic tc10();
    $display("tc10: flush during transfer");
    for (int d = 0; d < 8; d++) begin
      for (int i = 0; i < 4; i++) wr(ADDR_DOUT, 16'h6000 + 16'(i));
      wait_pclk(d);  // move the flush point
      wr(ADDR_CTRL, 16'h0001);
      wait_pclk(10);
      wr(ADDR_CTRL, 16'h0000);
      wait_pclk(10);
      rd(ADDR_STAT, 16'h0000);  // old words are gone
      wr(ADDR_DOUT, 16'h7000 + 16'(d));
      rd(ADDR_DIN, 16'h7000 + 16'(d));  // first word out is the new one
      wait_pclk(10);
      rd(ADDR_STAT, 16'h0000);
    end
  endtask

  int passed = 0;
  int failed = 0;

  // Run one test and report its own PASS or FAIL
  task automatic run_test(input int n);
    int errors_before = errors;
    case (n)
      1: tc1();
      2: tc2();
      3: tc3();
      4: tc4();
      5: tc5();
      6: tc6();
      7: tc7();
      8: tc8();
      9: tc9();
      10: tc10();
      default: $fatal(1, "Unknown test number %0d", n);
    endcase
    if (errors == errors_before) begin
      passed++;
      $display("[PASS] tc%0d", n);
    end else begin
      failed++;
      $display("[FAIL] tc%0d (%0d errors)", n, errors - errors_before);
    end
  endtask

  initial begin
    if (!$value$plusargs("TEST=%s", test)) test = "all";

    apply_reset();
    wait_pclk(2);

    if (test == "all") begin
      for (int i = 1; i <= 10; i++) run_test(i);
    end else begin
      int n;
      if ($sscanf(test, "tc%d", n) != 1) $fatal(1, "Unknown TEST=%s", test);
      run_test(n);
    end

    $display("SUMMARY: %0d passed, %0d failed", passed, failed);
    if (failed == 0) $display("RESULT: PASS");
    else $display("RESULT: FAIL");
    $finish;
  end

endmodule