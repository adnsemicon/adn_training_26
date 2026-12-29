/*
System-level APB3 slave testbench for apb3_slave_top.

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
| 0.3      | 2026-12-27 | Ashiqur Rahman Anik  | Reset and test selection fixes |

Author: Ashiqur Rahman Anik
*/

`timescale 1ns/1ps

module tb_apb3_slave_top;

  //==========================================================
  // PARAMETERS
  //==========================================================

  localparam int ADDR_WIDTH      = 2;
  localparam int DATA_WIDTH      = 16;
  localparam int FIFO_ADDR_WIDTH = 2;

  localparam logic [ADDR_WIDTH-1:0] ADDR_CTRL = 2'h0;
  localparam logic [ADDR_WIDTH-1:0] ADDR_STAT = 2'h1;
  localparam logic [ADDR_WIDTH-1:0] ADDR_DOUT = 2'h2;
  localparam logic [ADDR_WIDTH-1:0] ADDR_DIN  = 2'h3;


  //==========================================================
  // CLOCK AND RESET
  //==========================================================

  logic pclk     = 1'b0;
  logic loop_clk = 1'b0;
  logic presetn  = 1'b0;

  int    errors = 0;
  int    passed = 0;
  int    failed = 0;

  string test;
  int    test_num;


  //==========================================================
  // APB INTERFACE
  //==========================================================

  apb3_if #(
      ADDR_WIDTH,
      DATA_WIDTH
  ) apb_if (
      .pclk    (pclk),
      .presetn (presetn)
  );


  //==========================================================
  // DUT
  //==========================================================

  apb3_slave_top #(
      DATA_WIDTH,
      ADDR_WIDTH,
      FIFO_ADDR_WIDTH
  ) dut (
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


  //==========================================================
  // CLOCK GENERATION
  //==========================================================

  // Clocks start only after initial reset is released.

  task automatic start_clocks();

    fork
      forever #5.0  pclk     = ~pclk;     // 100 MHz
      forever #3.75 loop_clk = ~loop_clk; // 133.33 MHz
    join_none

  endtask


  //==========================================================
  // INITIAL RESET
  //==========================================================

  task automatic initial_reset();

    pclk     = 1'b0;
    loop_clk = 1'b0;
    presetn  = 1'b0;

    apb_if.reset_bus();

    $display("\nApplying initial reset...");

    // Hold reset active
    #30;

    // Release reset
    presetn = 1'b1;

    $display("Initial reset released.");

    // Start clocks once
    start_clocks();

  endtask


  //==========================================================
  // RUNTIME RESET
  //==========================================================

  task automatic apply_reset();

    $display("\nApplying runtime reset...");

    // Put APB master signals into idle
    apb_if.reset_bus();

    // Assert active-low reset
    presetn = 1'b0;

    #30;

    // Release reset
    presetn = 1'b1;

    $display("Runtime reset released.");

  endtask


  //==========================================================
  // WAIT FOR PCLK
  //==========================================================

  task automatic wait_pclk(input int n);

    repeat (n)
      @(posedge pclk);

  endtask


  //==========================================================
  // CHECK TASK
  //==========================================================

  task automatic check(
      input string name,
      input logic [DATA_WIDTH-1:0] got,
      input logic [DATA_WIDTH-1:0] exp
  );

    if (got !== exp) begin

      errors++;

      $display(
          "  FAIL: %s | Got: 0x%04h | Expected: 0x%04h",
          name, got, exp
      );

    end
    else begin

      $display(
          "  PASS: %s | Value: 0x%04h",
          name, got
      );

    end

  endtask


  //==========================================================
  // APB WRITE TASK
  //==========================================================

  task automatic wr(
      input logic [ADDR_WIDTH-1:0] addr,
      input logic [DATA_WIDTH-1:0] data,
      input logic exp_err = 1'b0
  );

    logic err;

    apb_if.write(addr, data, err);

    check(
        $sformatf("write error addr %0h", addr),
        DATA_WIDTH'(err),
        DATA_WIDTH'(exp_err)
    );

  endtask


  //==========================================================
  // APB READ TASK
  //==========================================================

  task automatic rd(
      input logic [ADDR_WIDTH-1:0] addr,
      input logic [DATA_WIDTH-1:0] exp,
      input logic exp_err = 1'b0
  );

    logic [DATA_WIDTH-1:0] data;
    logic                  err;

    apb_if.read(addr, data, err);

    check(
        $sformatf("read error addr %0h", addr),
        DATA_WIDTH'(err),
        DATA_WIDTH'(exp_err)
    );

    if (!exp_err) begin

      check(
          $sformatf("read data addr %0h", addr),
          data,
          exp
      );

    end

  endtask


  //==========================================================
  // TC1: RESET DEFAULTS FOR CTRL AND STAT
  //==========================================================

  task automatic tc1();

    $display("\n========== TC1: RESET TEST ==========");

    // Step 1: Check initial reset values
    rd(ADDR_CTRL, 16'h0000);
    rd(ADDR_STAT, 16'h0000);


    // Step 2: Put some data into the FIFO
    wr(ADDR_DOUT, 16'h1111);
    wr(ADDR_DOUT, 16'h2222);

    wait_pclk(10);


    // Step 3: Verify STAT is nonzero
    rd(ADDR_STAT, 16'h0102);


    // Step 4: Make CTRL nonzero
    wr(ADDR_CTRL, 16'h0001);
    rd(ADDR_CTRL, 16'h0001);


    // Step 5: Reassert reset
    apply_reset();

    wait_pclk(2);


    // Step 6: Immediately check APB bus idle
    check(
        "PSEL after reset",
        DATA_WIDTH'(apb_if.psel),
        16'h0000
    );

    check(
        "PENABLE after reset",
        DATA_WIDTH'(apb_if.penable),
        16'h0000
    );


    // Step 7: Check CTRL reset value
    rd(ADDR_CTRL, 16'h0000);


    // Step 8: Check STAT reset value
    rd(ADDR_STAT, 16'h0000);


    $display("========== TC1 COMPLETED ==========\n");

endtask

  //==========================================================
  // TC2: CTRL RESERVED BITS AND STAT READ-ONLY
  //==========================================================

  task automatic tc2();

    $display("\n========== TC2: CTRL AND STAT ACCESS ==========");

    wr(ADDR_CTRL, 16'hFFFE);

    rd(ADDR_CTRL, 16'h0000);

    wr(ADDR_CTRL, 16'h0001);

    rd(ADDR_CTRL, 16'h0001);

    wr(ADDR_CTRL, 16'h0000);

    wr(ADDR_STAT, 16'hFFFF, 1'b1);

    wait_pclk(10);

  endtask


  //==========================================================
  // TC3: READ/WRITE ACCESS VIOLATIONS
  //==========================================================

  task automatic tc3();

    $display("\n========== TC3: ACCESS VIOLATIONS ==========");

    // DOUT is write-only
    rd(ADDR_DOUT, 16'h0000, 1'b1);

    // DIN is read-only
    wr(ADDR_DIN, 16'h1234, 1'b1);

    // STAT is read-only
    wr(ADDR_STAT, 16'h1234, 1'b1);

    rd(ADDR_STAT, 16'h0000);

  endtask


  //==========================================================
  // TC4: SINGLE-WORD CDC LOOPBACK
  //==========================================================

  task automatic tc4();

    $display("\n========== TC4: SINGLE-WORD LOOPBACK ==========");

    wr(ADDR_DOUT, 16'hA5A5);

    rd(ADDR_DIN, 16'hA5A5);

    wait_pclk(10);

    rd(ADDR_STAT, 16'h0000);

  endtask


  //==========================================================
  // TC5: FOUR-WORD BACK-TO-BACK LOOPBACK
  //==========================================================

  task automatic tc5();

    $display("\n========== TC5: FOUR-WORD LOOPBACK ==========");

    // Write four words
    for (int i = 0; i < 4; i++) begin

      wr(ADDR_DOUT, 16'h1000 + 16'(i));

    end


    // Read four words
    for (int i = 0; i < 4; i++) begin

      rd(ADDR_DIN, 16'h1000 + 16'(i));

    end


    wait_pclk(10);

    rd(ADDR_STAT, 16'h0000);

  endtask


  //==========================================================
  // TC6: READ AND WRITE WAIT STATES
  //==========================================================

  task automatic tc6();

    $display("\n========== TC6: WAIT STATES ==========");


    // Read wait state
    wr(ADDR_DOUT, 16'hBEEF);

    rd(ADDR_DIN, 16'hBEEF);

    check(
        "read had wait states",
        16'(apb_if.wait_cycles > 0),
        16'h0001
    );

    $display(
        "  Read wait cycles = %0d",
        apb_if.wait_cycles
    );


    // Fill both FIFOs
    for (int i = 0; i < 8; i++) begin

      wr(ADDR_DOUT, 16'h2000 + 16'(i));

    end

    wait_pclk(10);


    // Free one entry
    rd(ADDR_DIN, 16'h2000);


    // Immediately write another word
    wr(ADDR_DOUT, 16'h2008);

    check(
        "write had wait states",
        16'(apb_if.wait_cycles > 0),
        16'h0001
    );

    $display(
        "  Write wait cycles = %0d",
        apb_if.wait_cycles
    );


    // Read remaining words
    for (int i = 1; i < 9; i++) begin

      rd(ADDR_DIN, 16'h2000 + 16'(i));

    end


    wait_pclk(10);

    rd(ADDR_STAT, 16'h0000);

  endtask


  //==========================================================
  // TC7: FLUSH AND RECOVERY
  //==========================================================

  task automatic tc7();

    $display("\n========== TC7: FLUSH AND RECOVERY ==========");


    // Store two words
    wr(ADDR_DOUT, 16'h1111);

    wr(ADDR_DOUT, 16'h2222);

    wait_pclk(10);


    // Check occupancy
    rd(ADDR_STAT, 16'h0102);


    // Assert FLUSH
    wr(ADDR_CTRL, 16'h0001);

    wait_pclk(10);


    // Writes should be blocked during flush
    wr(ADDR_DOUT, 16'h3333, 1'b1);

    // Reads should be blocked during flush
    rd(ADDR_DIN, 16'h0000, 1'b1);


    // Deassert FLUSH
    wr(ADDR_CTRL, 16'h0000);

    wait_pclk(10);


    // Check FIFO is empty
    rd(ADDR_STAT, 16'h0000);


    // Check recovery
    wr(ADDR_DOUT, 16'h4444);

    rd(ADDR_DIN, 16'h4444);

  endtask


  //==========================================================
  // TC8: FULL AND EMPTY OCCUPANCY
  //==========================================================

  task automatic tc8();

    $display("\n========== TC8: FULL AND EMPTY OCCUPANCY ==========");


    // Initially empty
    rd(ADDR_STAT, 16'h0000);


    // Fill both FIFOs
    for (int i = 0; i < 8; i++) begin

      wr(ADDR_DOUT, 16'h3000 + 16'(i));

    end

    wait_pclk(10);


    // Check full status
    // Expected: in=4, out=4, total=8
    rd(ADDR_STAT, 16'h0248);


    // Attempt ninth write
    apb_if.start_transfer(1'b1, ADDR_DOUT, 16'hDEAD);


    // PREADY must remain low while FIFO is full
    repeat (20) begin

      @(negedge pclk);

      check(
          "full: PREADY low",
          DATA_WIDTH'(apb_if.pready),
          16'h0000
      );

    end


    // Reset to release the pending APB transfer
    apply_reset();

    wait_pclk(2);


    // Check reset cleared FIFO status
    rd(ADDR_STAT, 16'h0000);


    // Attempt read from empty FIFO
    apb_if.start_transfer(1'b0, ADDR_DIN, '0);


    // PREADY must remain low while FIFO is empty
    repeat (20) begin

      @(negedge pclk);

      check(
          "empty: PREADY low",
          DATA_WIDTH'(apb_if.pready),
          16'h0000
      );

    end


    // Reset to release the pending APB transfer
    apply_reset();

    wait_pclk(2);

  endtask


  //==========================================================
  // TC9: RESET DURING OPERATION
  //==========================================================

  task automatic tc9();

    $display("\n========== TC9: RESET DURING OPERATION ==========");


    for (int d = 0; d < 8; d++) begin

      wr(ADDR_DOUT, 16'h4000);

      wr(ADDR_DOUT, 16'h4001);

      wr(ADDR_DOUT, 16'h4002);


      // Change reset timing
      #(d * 3);


      // Reset while data may be crossing clock domains
      apply_reset();

      wait_pclk(2);


      // Verify reset values
      rd(ADDR_CTRL, 16'h0000);

      rd(ADDR_STAT, 16'h0000);


      // Verify recovery
      wr(ADDR_DOUT, 16'h5000 + 16'(d));

      rd(ADDR_DIN, 16'h5000 + 16'(d));

    end

  endtask


  //==========================================================
  // TC10: FLUSH DURING TRANSFER
  //==========================================================

  task automatic tc10();

    $display("\n========== TC10: FLUSH DURING TRANSFER ==========");


    for (int d = 0; d < 8; d++) begin


      // Write four words
      for (int i = 0; i < 4; i++) begin

        wr(ADDR_DOUT, 16'h6000 + 16'(i));

      end


      // Change flush timing
      wait_pclk(d);


      // Assert flush
      wr(ADDR_CTRL, 16'h0001);

      wait_pclk(10);


      // Deassert flush
      wr(ADDR_CTRL, 16'h0000);

      wait_pclk(10);


      // Old data should be removed
      rd(ADDR_STAT, 16'h0000);


      // Verify new transfer works
      wr(ADDR_DOUT, 16'h7000 + 16'(d));

      rd(ADDR_DIN, 16'h7000 + 16'(d));


      wait_pclk(10);

      rd(ADDR_STAT, 16'h0000);

    end

  endtask


  //==========================================================
  // TEST EXECUTION AND RESULT REPORTING
  //==========================================================

  task automatic run_test(input int n);

    int errors_before;

    errors_before = errors;


    case (n)

      1:  tc1();
      2:  tc2();
      3:  tc3();
      4:  tc4();
      5:  tc5();
      6:  tc6();
      7:  tc7();
      8:  tc8();
      9:  tc9();
      10: tc10();

      default:
        $fatal(1, "Unknown test number: %0d", n);

    endcase


    if (errors == errors_before) begin

      passed++;

      $display("\n[PASS] TC%0d\n", n);

    end
    else begin

      failed++;

      $display(
          "\n[FAIL] TC%0d | Errors: %0d\n",
          n,
          errors - errors_before
      );

    end

  endtask


  //==========================================================
  // VCD DUMP
  //==========================================================

  initial begin

    $dumpfile("apb3_wave.vcd");

    $dumpvars(0, tb_apb3_slave_top);

  end


  //==========================================================
  // MAIN TESTBENCH
  //==========================================================

  initial begin

    // Default test selection
    if (!$value$plusargs("TEST=%s", test)) begin

      test = "all";

    end


    $display("\n========================================");
    $display("       APB3 CDC FIFO TESTBENCH");
    $display("       Selected test: %s", test);
    $display("========================================");


    // Initial reset and clock startup
    initial_reset();

    wait_pclk(2);


    // Run all tests
    if (test == "all") begin

      for (int i = 1; i <= 10; i++) begin

        run_test(i);

      end

    end

    // Run an individual test
    else begin

      if ($sscanf(test, "tc%0d", test_num) != 1) begin

        $fatal(1, "Invalid TEST selection: %s", test);

      end

      run_test(test_num);

    end


    // Final report
    $display("\n========================================");
    $display("          SIMULATION SUMMARY");
    $display("========================================");

    $display("Total tests : %0d", passed + failed);

    $display("Passed      : %0d", passed);

    $display("Failed      : %0d", failed);

    $display("Total errors: %0d", errors);

    $display("========================================");


    if (failed == 0) begin

      $display("\nALL TESTS PASSED!");

    end
    else begin

      $display("\nSOME TESTS FAILED!");

    end


    $finish;

  end

endmodule