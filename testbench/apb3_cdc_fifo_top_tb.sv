/*

| TEST CASE | DATE       | AUTHOR | DESCRIPTION                                                        |
|-----------|------------|--------|--------------------------------------------------------------------|
| TC_001    | 2026-12-27 |        | Asynchronous active-low reset and initial state check              |
| TC_002    | 2026-12-27 |        | Single word loopback (DOUT write, DIN read)                        |
| TC_003    | 2026-12-27 |        | Fill all 8 slots, check STAT, drain to empty                       |
| TC_004    | 2026-12-27 |        | Overflow protection: write when full ends with PSLVERR             |
| TC_005    | 2026-12-27 |        | Underflow protection: read when empty ends with PSLVERR            |
| TC_006    | 2026-12-27 |        | Reset with data stored and clean recovery                          |
| TC_007    | 2026-12-27 |        | Randomized mixed write and read traffic                            |
| TC_008    | 2026-12-27 |        | Back-to-back APB transfers                                         |
| TC_009    | 2026-12-27 |        | Boundary conditions: refill at full, read of in-flight data        |
| TC_010    | 2026-12-27 |        | CTRL.FLUSH: data dropped, FIFO registers blocked                   |
| TC_011    | 2026-12-27 |        | Wrong access direction and reserved CTRL bits                      |
| TC_012    | 2026-12-27 |        | Loopback with several pclk and loop_clk ratios                     |
| TC_ALL    | 2026-12-27 |        | Run all test cases in sequence                                     |

This file is part of adnsemicon/adn_common
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/

module apb3_cdc_fifo_top_tb;

  `TESTBENCH_SETUP

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // LOCALPARAMS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  localparam int DATA_WIDTH = 16;
  localparam int CAPACITY = 8;  // two FIFOs of depth 4
  localparam int STUCK_CYCLES = 4;

  localparam logic [1:0] ADDR_CTRL = 2'h0;
  localparam logic [1:0] ADDR_STAT = 2'h1;
  localparam logic [1:0] ADDR_DOUT = 2'h2;
  localparam logic [1:0] ADDR_DIN = 2'h3;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic                  pclk = 1'b0;
  logic                  loop_clk = 1'b0;
  logic                  presetn = 1'b1;

  logic [           1:0] paddr;
  logic                  pwrite;
  logic                  psel;
  logic                  penable;
  logic [DATA_WIDTH-1:0] pwdata;
  logic [DATA_WIDTH-1:0] prdata;
  logic                  pready;
  logic                  pslverr;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // VARIABLES
  //////////////////////////////////////////////////////////////////////////////////////////////////

  // Reference queue for end-to-end scoreboard data integrity check
  logic [DATA_WIDTH-1:0] expected_q                                [$];
  bit                    flush_on;  // copy of CTRL.FLUSH

  bit                    clk_en;
  realtime               pclk_half = 5ns;
  realtime               loop_half = 3.5ns;

  bit                    back_to_back;  // no idle cycle between transfers
  logic                  last_err;
  int                    last_waits;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // COVERAGE
  //////////////////////////////////////////////////////////////////////////////////////////////////

  covergroup apb_cov @(posedge pclk);
    option.per_instance = 1;

    cp_reset: coverpoint presetn {bins asserted = {1'b0}; bins deasserted = {1'b1};}

    cp_addr: coverpoint paddr iff (psel && penable && pready) {
      bins ctrl = {ADDR_CTRL}; bins stat = {ADDR_STAT};
      bins dout = {ADDR_DOUT}; bins din = {ADDR_DIN};
    }

    cp_write: coverpoint pwrite iff (psel && penable && pready) {
      bins read = {1'b0}; bins write = {1'b1};
    }

    cp_error: coverpoint pslverr iff (psel && penable && pready) {
      bins okay = {1'b0}; bins error = {1'b1};
    }

    cp_wait: coverpoint (psel && penable && !pready) {bins waited = {1'b1};}

    cross_addr_write: cross cp_addr, cp_write;
  endgroup

  covergroup apb_data_cov with function sample (logic [DATA_WIDTH-1:0] data_val);
    option.per_instance = 1;

    cp_data_pattern: coverpoint data_val {
      bins zeros = {16'h0000};
      bins ones = {16'hFFFF};
      bins alt_aa = {16'hAAAA};
      bins alt_55 = {16'h5555};
      bins others = default;
    }
  endgroup

  apb_cov      apb_cov_inst = new();
  apb_data_cov data_cov_inst = new();

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // RTLS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  apb3_cdc_fifo_top #(
      .STUCK_CYCLES(STUCK_CYCLES)
  ) dut (
      .pclk    (pclk),
      .presetn (presetn),
      .loop_clk(loop_clk),
      .paddr   (paddr),
      .pwrite  (pwrite),
      .psel    (psel),
      .penable (penable),
      .pwdata  (pwdata),
      .prdata  (prdata),
      .pready  (pready),
      .pslverr (pslverr)
  );

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SEQUENTIALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  // Scoreboard: looks only at completed APB transfers
  always @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
      expected_q.delete();
      flush_on = 1'b0;
    end else if (psel && penable && pready) begin
      if (pwrite && paddr == ADDR_CTRL) begin
        flush_on = pwdata[0];
        if (flush_on) expected_q.delete();
      end else if (pwrite && paddr == ADDR_DOUT && !flush_on) begin
        if (pslverr) begin
          `NOTE_CASE(expected_q.size() == CAPACITY)  // refused only when full
        end else begin
          expected_q.push_back(pwdata);
          data_cov_inst.sample(pwdata);
          `NOTE_CASE(expected_q.size() <= CAPACITY)
        end
      end else if (!pwrite && paddr == ADDR_DIN && !flush_on) begin
        if (pslverr) begin
          `NOTE_CASE(expected_q.size() == 0)  // refused only when empty
        end else if (expected_q.size() > 0) begin
          automatic logic [DATA_WIDTH-1:0] exp = expected_q.pop_front();
          if (`DEBUG) $display("[INFO] Read exp=0x%04h got=0x%04h [%0t]", exp, prdata, $realtime);
          if (prdata !== exp) begin
            $display("[FAIL] Read data mismatch: exp=0x%04h got=0x%04h [%0t]", exp, prdata,
                     $realtime);
          end
          `NOTE_CASE(prdata === exp)
        end else begin
          $display("[FAIL] Read succeeded with scoreboard empty [%0t]", $realtime);
          `NOTE_CASE(1'b0)
        end
      end
    end
  end

  // APB protocol check: PSLVERR only in the completing cycle
  always @(posedge pclk) begin
    if (presetn && pslverr) begin
      `NOTE_CASE(psel && penable && pready)
    end
  end

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // METHODS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  // Starts both clocks. They run until stop_clocks()
  task automatic start_clocks();
    clk_en = 1'b1;
    fork
      while (clk_en) begin
        #(pclk_half);
        if (clk_en) pclk = ~pclk;
      end
      while (clk_en) begin
        #(loop_half);
        if (clk_en) loop_clk = ~loop_clk;
      end
    join_none
  endtask

  task automatic stop_clocks();
    clk_en = 1'b0;
    #100ns;  // longer than any half period, so both loops have ended
    pclk     = 1'b0;
    loop_clk = 1'b0;
  endtask

  // Waits for data and pointers to cross both domains
  task automatic settle();
    repeat (8) @(posedge pclk);
    repeat (8) @(posedge loop_clk);
    repeat (8) @(posedge pclk);
    @(negedge pclk);
  endtask

  // Active-low reset with the clocks stopped, then clock generation
  task automatic apply_reset();
    stop_clocks();
    psel         = 1'b0;
    penable      = 1'b0;
    pwrite       = 1'b0;
    paddr        = ADDR_STAT;
    pwdata       = '0;
    back_to_back = 1'b0;
    presetn      = 1'b0;
    #20ns;
    psel = 1'b1;  // look at STAT while still in reset
    #10ns;
    `NOTE_CASE(prdata === '0)
    `NOTE_CASE(pslverr === 1'b0)
    psel = 1'b0;
    #20ns;
    presetn = 1'b1;
    #10ns;
    start_clocks();
    settle();
  endtask

  // One complete APB transfer
  task automatic apb_xfer(input logic wr, input logic [1:0] addr,
                          input logic [DATA_WIDTH-1:0] wdata,
                          output logic [DATA_WIDTH-1:0] rdata);
    if (!back_to_back) @(negedge pclk);
    psel    = 1'b1;
    penable = 1'b0;
    pwrite  = wr;
    paddr   = addr;
    pwdata  = wdata;
    @(negedge pclk);
    penable    = 1'b1;
    last_waits = 0;
    @(posedge pclk);
    while (!pready && last_waits < 200) begin
      last_waits++;
      @(posedge pclk);
    end
    `NOTE_CASE(pready === 1'b1)  // no hang
    rdata    = prdata;
    last_err = pslverr;
    @(negedge pclk);
    psel    = 1'b0;
    penable = 1'b0;
  endtask

  // Write DOUT, must be accepted
  task automatic write_word(input logic [DATA_WIDTH-1:0] value);
    logic [DATA_WIDTH-1:0] unused;
    apb_xfer(1'b1, ADDR_DOUT, value, unused);
    `NOTE_CASE(last_err === 1'b0)
  endtask

  // Write DOUT, must be refused
  task automatic try_write(input logic [DATA_WIDTH-1:0] value);
    logic [DATA_WIDTH-1:0] unused;
    apb_xfer(1'b1, ADDR_DOUT, value, unused);
    `NOTE_CASE(last_err === 1'b1)
  endtask

  // Read DIN, must succeed (data is checked by the scoreboard)
  task automatic read_word(output logic [DATA_WIDTH-1:0] value);
    apb_xfer(1'b0, ADDR_DIN, '0, value);
    `NOTE_CASE(last_err === 1'b0)
  endtask

  // Read DIN, must be refused
  task automatic try_read();
    logic [DATA_WIDTH-1:0] value;
    apb_xfer(1'b0, ADDR_DIN, '0, value);
    `NOTE_CASE(last_err === 1'b1)
    `NOTE_CASE(value === '0)
  endtask

  task automatic write_ctrl(input logic [DATA_WIDTH-1:0] value);
    logic [DATA_WIDTH-1:0] unused;
    apb_xfer(1'b1, ADDR_CTRL, value, unused);
    `NOTE_CASE(last_err === 1'b0)
  endtask

  // STAT = {count_in[9:7], count_out[6:4], total[3:0]}
  task automatic check_stat(input int c_in, input int c_out);
    logic [DATA_WIDTH-1:0] value;
    apb_xfer(1'b0, ADDR_STAT, '0, value);
    `NOTE_CASE(last_err === 1'b0)
    `NOTE_CASE(value === DATA_WIDTH'((c_in << 7) | (c_out << 4) | (c_in + c_out)))
  endtask

  // TC_001: Reset assertion and de-assertion verification
  task automatic tc_reset();
    logic [DATA_WIDTH-1:0] value;
    apply_reset();
    apb_xfer(1'b0, ADDR_CTRL, '0, value);
    `NOTE_CASE(value === '0)
    `NOTE_CASE(last_waits == 0)
    check_stat(0, 0);
  endtask

  // TC_002: Single word loopback
  task automatic tc_single_transfer();
    automatic logic [DATA_WIDTH-1:0] patterns[4] = '{16'h0000, 16'h5555, 16'hAAAA, 16'hFFFF};
    logic [DATA_WIDTH-1:0] rd_data;
    apply_reset();

    for (int p = 0; p < 4; p++) begin
      write_word(patterns[p]);
      read_word(rd_data);
      `NOTE_CASE(rd_data === patterns[p])
      `NOTE_CASE(last_waits > 0)  // data was still crossing
      settle();
      check_stat(0, 0);
    end
  endtask

  // TC_003: Fill all 8 slots and drain
  task automatic tc_burst_fill_drain();
    logic [DATA_WIDTH-1:0] rd_data;
    apply_reset();

    for (int i = 0; i < 3; i++) write_word(16'h1000 + 16'(i));
    settle();
    check_stat(3, 0);  // unequal counts
    for (int i = 3; i < CAPACITY; i++) write_word(16'h1000 + 16'(i));
    settle();
    check_stat(4, 4);

    for (int i = 0; i < CAPACITY; i++) read_word(rd_data);
    settle();
    check_stat(0, 0);
    `NOTE_CASE(expected_q.size() == 0)
  endtask

  // TC_004: Overflow protection
  task automatic tc_overflow();
    logic [DATA_WIDTH-1:0] rd_data;
    apply_reset();

    for (int i = 0; i < CAPACITY; i++) write_word(16'h2000 + 16'(i));
    settle();
    try_write(16'hDEAD);
    `NOTE_CASE(last_waits == STUCK_CYCLES)
    check_stat(4, 4);

    for (int i = 0; i < CAPACITY; i++) begin
      read_word(rd_data);
      `NOTE_CASE(rd_data === 16'h2000 + 16'(i))
    end
  endtask

  // TC_005: Underflow protection
  task automatic tc_underflow();
    apply_reset();
    try_read();
    `NOTE_CASE(last_waits == STUCK_CYCLES)
    check_stat(0, 0);
  endtask

  // TC_006: Reset with data stored and clean recovery
  task automatic tc_mid_transfer_reset();
    logic [DATA_WIDTH-1:0] rd_data;
    apply_reset();
    for (int i = 0; i < 5; i++) write_word(16'h3000 + 16'(i));

    apply_reset();
    check_stat(0, 0);
    try_read();

    write_word(16'h55AA);
    read_word(rd_data);
    `NOTE_CASE(rd_data === 16'h55AA)
  endtask

  // TC_007: Randomized mixed traffic (one APB master, so transfers are interleaved)
  task automatic tc_concurrent_random();
    localparam int NUM_TRANSFERS = 1000;
    logic [DATA_WIDTH-1:0] value;
    apply_reset();

    for (int i = 0; i < NUM_TRANSFERS; i++) begin
      automatic int bias = ((i / 100) % 2) ? 70 : 30;  // fill phases and drain phases
      if ($urandom_range(0, 99) < bias) apb_xfer(1'b1, ADDR_DOUT, 16'($urandom), value);
      else apb_xfer(1'b0, ADDR_DIN, '0, value);
      // the scoreboard checks data and every PSLVERR
      repeat ($urandom_range(0, 3)) @(posedge pclk);
    end
  endtask

  // TC_008: Back-to-back APB transfers
  task automatic tc_stress_back_to_back();
    logic [DATA_WIDTH-1:0] rd_data;
    apply_reset();
    @(negedge pclk);
    back_to_back = 1'b1;
    for (int burst = 0; burst < 30; burst++) begin
      for (int i = 0; i < 5; i++) write_word(16'((burst << 8) | i));
      for (int i = 0; i < 5; i++) read_word(rd_data);
    end
    back_to_back = 1'b0;
    `NOTE_CASE(expected_q.size() == 0)
  endtask

  // TC_009: Boundary conditions
  task automatic tc_corner_cases();
    logic [DATA_WIDTH-1:0] rd_data;
    apply_reset();
    for (int i = 0; i < CAPACITY; i++) write_word(16'h4000 + 16'(i));
    settle();

    // Free one slot and write at once: may wait, must not fail
    for (int i = 0; i < 20; i++) begin
      read_word(rd_data);
      write_word(16'h4100 + 16'(i));
    end
    for (int i = 0; i < CAPACITY; i++) read_word(rd_data);
    `NOTE_CASE(rd_data === 16'h4113)
    try_read();
  endtask

  // TC_010: CTRL.FLUSH
  task automatic tc_flush();
    logic [DATA_WIDTH-1:0] value;
    apply_reset();
    for (int i = 0; i < 6; i++) write_word(16'h5000 + 16'(i));

    write_ctrl(16'h0001);
    apb_xfer(1'b0, ADDR_CTRL, '0, value);
    `NOTE_CASE(value === 16'h0001)
    try_write(16'hDEAD);
    try_read();
    check_stat(0, 0);

    write_ctrl(16'h0000);
    try_read();  // old data must be gone
    write_word(16'h5A5A);
    read_word(value);
    `NOTE_CASE(value === 16'h5A5A)
  endtask

  // TC_011: Wrong access direction and reserved CTRL bits
  task automatic tc_illegal_access();
    logic [DATA_WIDTH-1:0] value;
    apply_reset();

    apb_xfer(1'b1, ADDR_STAT, 16'hFFFF, value);
    `NOTE_CASE(last_err === 1'b1)
    apb_xfer(1'b1, ADDR_DIN, 16'hFFFF, value);
    `NOTE_CASE(last_err === 1'b1)
    apb_xfer(1'b0, ADDR_DOUT, '0, value);
    `NOTE_CASE(last_err === 1'b1)
    check_stat(0, 0);

    write_ctrl(16'hFFFE);
    apb_xfer(1'b0, ADDR_CTRL, '0, value);
    `NOTE_CASE(value === '0)
  endtask

  // TC_012: Several clock ratios
  task automatic tc_clock_ratios();
    automatic realtime p_half[4] = '{3.5ns, 5ns, 3ns, 31ns};
    automatic realtime l_half[4] = '{5ns, 3.5ns, 31ns, 3ns};
    logic [DATA_WIDTH-1:0] rd_data;

    for (int r = 0; r < 4; r++) begin
      stop_clocks();
      pclk_half = p_half[r];
      loop_half = l_half[r];
      apply_reset();
      try_read();
      for (int i = 0; i < CAPACITY; i++) write_word(16'h6000 + 16'(i));
      settle();
      check_stat(4, 4);
      try_write(16'hDEAD);
      for (int i = 0; i < CAPACITY; i++) read_word(rd_data);
      for (int i = 0; i < 20; i++) begin
        write_word(16'h6100 + 16'(i));
        read_word(rd_data);
      end
    end

    stop_clocks();
    pclk_half = 5ns;
    loop_half = 3.5ns;
  endtask

  // Runs all test cases in sequence
  task automatic run_all();
    tc_reset();
    tc_single_transfer();
    tc_burst_fill_drain();
    tc_overflow();
    tc_underflow();
    tc_mid_transfer_reset();
    tc_concurrent_random();
    tc_stress_back_to_back();
    tc_corner_cases();
    tc_flush();
    tc_illegal_access();
    tc_clock_ratios();
  endtask

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // PROCEDURALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  initial begin  // main initial
    automatic int iterations;
    iterations = (`COUNT > 0) ? `COUNT : 1;

    for (int iter = 0; iter < iterations; iter++) begin
      case (`TEST)
        "TC_001":                  tc_reset();
        "TC_002":                  tc_single_transfer();
        "TC_003":                  tc_burst_fill_drain();
        "TC_004":                  tc_overflow();
        "TC_005":                  tc_underflow();
        "TC_006":                  tc_mid_transfer_reset();
        "TC_007":                  tc_concurrent_random();
        "TC_008":                  tc_stress_back_to_back();
        "TC_009":                  tc_corner_cases();
        "TC_010":                  tc_flush();
        "TC_011":                  tc_illegal_access();
        "TC_012":                  tc_clock_ratios();
        "TC_ALL", "all", "default": run_all();
        default: begin
          $display("Unrecognized test name '%s', running TC_ALL", `TEST);
          run_all();
        end
      endcase
    end

    #100ns;
    $finish;
  end

endmodule