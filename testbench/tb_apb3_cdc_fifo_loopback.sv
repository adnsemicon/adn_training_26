`timescale 1ns/1ps

module tb_apb3_cdc_fifo_loopback;

  localparam int DATA_WIDTH = 16;
  localparam int APB_TIMEOUT = 2000;

  // ------------------------------------------------------------
  // Clocks: 100 MHz APB clock and approximately 133 MHz loop clock
  // ------------------------------------------------------------
  logic pclk_i = 1'b0;
  logic loop_clk_i = 1'b0;

  always #5.000 pclk_i = ~pclk_i;       // 10 ns period
  always #3.759 loop_clk_i = ~loop_clk_i; // ~7.518 ns period

  // ------------------------------------------------------------
  // APB3 interface
  // ------------------------------------------------------------
  logic        preset_ni;
  logic        psel_i;
  logic        penable_i;
  logic        pwrite_i;
  logic [1:0]  paddr_i;
  logic [15:0] pwdata_i;

  wire [15:0]  prdata_o;
  wire         pready_o;
  wire         pslverr_o;

  // ------------------------------------------------------------
  // DUT
  // Assumed top-level module/port contract from project discussion.
  // ------------------------------------------------------------
  adn_apb3_cdc_fifo_loopback dut (
    .pclk_i     (pclk_i),
    .preset_ni  (preset_ni),
    .psel_i     (psel_i),
    .penable_i  (penable_i),
    .pwrite_i   (pwrite_i),
    .paddr_i    (paddr_i),
    .pwdata_i   (pwdata_i),
    .loop_clk_i (loop_clk_i),
    .prdata_o   (prdata_o),
    .pready_o   (pready_o),
    .pslverr_o  (pslverr_o)
  );

  // Word-address register map used by this testbench.
  localparam logic [1:0] ADDR_CTRL = 2'b00;
  localparam logic [1:0] ADDR_STAT = 2'b01;
  localparam logic [1:0] ADDR_DOUT = 2'b10;
  localparam logic [1:0] ADDR_DIN  = 2'b11;

  int pass_count = 0;
  int fail_count = 0;

  // ------------------------------------------------------------
  // APB WRITE TASK
  // Holds address/control/data stable throughout ACCESS wait states.
  // Completes only when PREADY is sampled high on PCLK.
  // ------------------------------------------------------------
  task automatic apb_write(
    input logic [1:0]  address,
    input logic [15:0] write_data
  );
    int wait_count;
    begin
      @(negedge pclk_i);
      psel_i    = 1'b1;
      penable_i = 1'b0;
      pwrite_i  = 1'b1;
      paddr_i   = address;
      pwdata_i  = write_data;

      // SETUP -> ACCESS
      @(negedge pclk_i);
      penable_i = 1'b1;

      wait_count = 0;
      do begin
        @(posedge pclk_i);
        wait_count++;
        if (pslverr_o)
          $fatal(1, "[APB WRITE] PSLVERR asserted at address %0h", address);
      end while (!pready_o && wait_count < APB_TIMEOUT);

      if (!pready_o)
        $fatal(1, "[APB WRITE TIMEOUT] address=%0h data=%04h",
               address, write_data);

      // End transfer after the completing clock edge.
      @(negedge pclk_i);
      psel_i    = 1'b0;
      penable_i = 1'b0;
      pwrite_i  = 1'b0;
      paddr_i   = '0;
      pwdata_i  = '0;

      $display("[%0t] APB WRITE address=%0h data=%04h completed after %0d ACCESS cycles",
               $time, address, write_data, wait_count);
    end
  endtask

  // ------------------------------------------------------------
  // APB READ TASK
  // Captures PRDATA on the PCLK edge where PREADY is high.
  // ------------------------------------------------------------
  task automatic apb_read(
    input  logic [1:0] address,
    output logic [15:0] read_data
  );
    int wait_count;
    begin
      @(negedge pclk_i);
      psel_i    = 1'b1;
      penable_i = 1'b0;
      pwrite_i  = 1'b0;
      paddr_i   = address;
      pwdata_i  = '0;

      @(negedge pclk_i);
      penable_i = 1'b1;

      wait_count = 0;
      do begin
        @(posedge pclk_i);
        wait_count++;
        if (pslverr_o)
          $fatal(1, "[APB READ] PSLVERR asserted at address %0h", address);
      end while (!pready_o && wait_count < APB_TIMEOUT);

      if (!pready_o)
        $fatal(1, "[APB READ TIMEOUT] address=%0h", address);

      read_data = prdata_o;

      @(negedge pclk_i);
      psel_i    = 1'b0;
      penable_i = 1'b0;
      paddr_i   = '0;

      $display("[%0t] APB READ  address=%0h data=%04h completed after %0d ACCESS cycles",
               $time, address, read_data, wait_count);
    end
  endtask

  task automatic check_data(
    input logic [15:0] actual,
    input logic [15:0] expected,
    input string      test_name
  );
    begin
      if (actual === expected) begin
        pass_count++;
        $display("[PASS] %s: expected=%04h actual=%04h",
                 test_name, expected, actual);
      end else begin
        fail_count++;
        $error("[FAIL] %s: expected=%04h actual=%04h",
               test_name, expected, actual);
      end
    end
  endtask

  // ------------------------------------------------------------
  // MAIN TEST
  // ------------------------------------------------------------
  logic [15:0] read_data;
  logic [15:0] stat_data;
  logic [15:0] test_words [0:3];

  initial begin
    // Initialize APB inputs.
    preset_ni = 1'b0;
    psel_i    = 1'b0;
    penable_i = 1'b0;
    pwrite_i  = 1'b0;
    paddr_i   = '0;
    pwdata_i  = '0;

    test_words[0] = 16'h1234;
    test_words[1] = 16'hABCD;
    test_words[2] = 16'h5678;
    test_words[3] = 16'hDEAD;

    $display("\n==================================================");
    $display(" APB3 DUAL CDC FIFO LOOPBACK TEST START");
    $display("==================================================");

    // Apply reset across both clock domains.
    repeat (5) @(posedge pclk_i);
    preset_ni = 1'b1;
    repeat (8) @(posedge pclk_i);
    repeat (8) @(posedge loop_clk_i);

    // Test 1: CTRL reset value should be zero.
    apb_read(ADDR_CTRL, read_data);
    check_data(read_data, 16'h0000, "CTRL reset value");

    // Test 2: Send four words through DOUT.
    // The output FIFO writes in the 100 MHz domain.
    // The loopback transfers in the 133 MHz domain.
    // The input FIFO stores returned data for the APB read side.
    for (int i = 0; i < 4; i++) begin
      apb_write(ADDR_DOUT, test_words[i]);
    end

    // Allow pointer synchronization and loopback transfers to progress.
    repeat (30) @(posedge loop_clk_i);
    repeat (10) @(posedge pclk_i);

    // Test 3: Read the four returned words in FIFO order.
    for (int i = 0; i < 4; i++) begin
      apb_read(ADDR_DIN, read_data);
      check_data(read_data, test_words[i],
                 $sformatf("Loopback data word %0d", i));
    end

    // Test 4: Read STAT. Reserved bits [15:10] must be zero.
    apb_read(ADDR_STAT, stat_data);
    if (stat_data[15:10] == 6'b0) begin
      pass_count++;
      $display("[PASS] STAT reserved bits are zero: STAT=%04h", stat_data);
    end else begin
      fail_count++;
      $error("[FAIL] STAT reserved bits are nonzero: STAT=%04h", stat_data);
    end

    // Test 5: Exercise CTRL.FLUSH.
    // Write FLUSH=1, then clear it. Allow both local reset
    // synchronizers to release before sending another word.
    apb_write(ADDR_CTRL, 16'h0001);
    repeat (4) @(posedge pclk_i);
    apb_write(ADDR_CTRL, 16'h0000);
    repeat (8) @(posedge pclk_i);
    repeat (8) @(posedge loop_clk_i);

    // Verify that the design can transfer data after flush.
    apb_write(ADDR_DOUT, 16'hCAFE);
    repeat (20) @(posedge loop_clk_i);
    apb_read(ADDR_DIN, read_data);
    check_data(read_data, 16'hCAFE, "Data transfer after flush");

    // Final result.
    $display("\n==================================================");
    $display(" TEST SUMMARY: PASS=%0d FAIL=%0d", pass_count, fail_count);
    $display("==================================================");

    if (fail_count == 0)
      $display("OVERALL RESULT: PASS");
    else
      $fatal(1, "OVERALL RESULT: FAIL");

    #20;
    $finish;
  end

  // Global simulation watchdog.
  initial begin
    #200000;
    $fatal(1, "GLOBAL TESTBENCH TIMEOUT");
  end

endmodule
