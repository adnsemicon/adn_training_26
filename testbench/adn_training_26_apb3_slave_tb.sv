/*

System-level APB3 slave testbench for `adn_training_26_apb3_slave_top`.

| TEST NAME      | DATE       | AUTHOR        | DESCRIPTION                                                      |
|----------------|------------|---------------|------------------------------------------------------------------|
| tc1            | 2026-12-25 | shantanu-paul | Reset defaults for CTRL and STAT                                 |
| tc2            | 2026-12-25 | shantanu-paul | WARL behavior on CTRL and write error on STAT                    |
| tc3            | 2026-12-25 | shantanu-paul | RO/WO access violations return pslverr                           |
| tc4            | 2026-12-25 | shantanu-paul | Single-word CDC loopback                                         |
| tc5            | 2026-12-25 | shantanu-paul | 4-word burst CDC loopback                                        |
| tc6            | 2026-12-25 | shantanu-paul | Wait-state stall (pready=0) on empty DIN read                    |
| tc7            | 2026-12-25 | shantanu-paul | Level-sensitive FLUSH (CTRL[0]) and recovery                     |
| all / default  | 2026-12-25 | shantanu-paul | Runs baseline regression tc1-tc7                                 |

| REVISION | DATE       | AUTHOR        | DESCRIPTION     |
|----------|------------|---------------|-----------------|
| 0.1      | 2026-12-25 | shantanu-paul | Initial version |

Author : shantanu-paul (shantanu.paul.ee@gmail.com)
This file is part of adnsemicon/adn_training_26
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/

module adn_training_26_apb3_slave_tb;

  `TESTBENCH_SETUP

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // LOCALPARAMS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  localparam int ADDR_WIDTH  = 2;
  localparam int DATA_WIDTH  = 16;
  localparam int FIFO_SIZE   = 2;
  localparam int SYNC_STAGES = 2;

  localparam logic [ADDR_WIDTH-1:0] ADDR_CTRL = 2'h0;
  localparam logic [ADDR_WIDTH-1:0] ADDR_STAT = 2'h1;
  localparam logic [ADDR_WIDTH-1:0] ADDR_DOUT = 2'h2;
  localparam logic [ADDR_WIDTH-1:0] ADDR_DIN  = 2'h3;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  logic pclk;
  logic presetn;
  logic clk_133;
  logic rst_133_n;

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // INTERFACES
  //////////////////////////////////////////////////////////////////////////////////////////////////

  adn_training_26_apb3_if #(ADDR_WIDTH, DATA_WIDTH) apb_if (
      .pclk    (pclk),
      .presetn (presetn)
  );

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // RTLS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  adn_training_26_apb3_slave_top #(ADDR_WIDTH, DATA_WIDTH, FIFO_SIZE, SYNC_STAGES) dut (
      .pclk      (pclk),
      .presetn   (presetn),
      .paddr     (apb_if.paddr),
      .pwrite    (apb_if.pwrite),
      .psel      (apb_if.psel),
      .penable   (apb_if.penable),
      .pwdata    (apb_if.pwdata),
      .prdata    (apb_if.prdata),
      .pready    (apb_if.pready),
      .pslverr   (apb_if.pslverr),
      .clk_133   (clk_133),
      .rst_133_n (rst_133_n)
  );

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // METHODS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  // Clock generation (100 MHz pclk, 133.33 MHz clk_133)
  task automatic start_clock();
    fork
      forever #5.0  pclk    = ~pclk;
      forever #3.75 clk_133 = ~clk_133;
    join_none
  endtask

  // Initialize signals and apply active-low dual-domain reset
  task automatic apply_reset();
    pclk      = 1'b0;
    clk_133   = 1'b0;
    presetn   = 1'b0;
    rst_133_n = 1'b0;
    apb_if.reset_bus();
    #20;
    presetn   = 1'b1;
    rst_133_n = 1'b1;
  endtask

  task automatic wait_pclk(input int n);
    repeat (n) @(posedge pclk);
  endtask

  // Test cases
  `include "adn_training_26_apb3_slave_tb/tc1.sv"
  `include "adn_training_26_apb3_slave_tb/tc2.sv"
  `include "adn_training_26_apb3_slave_tb/tc3.sv"
  `include "adn_training_26_apb3_slave_tb/tc4.sv"
  `include "adn_training_26_apb3_slave_tb/tc5.sv"
  `include "adn_training_26_apb3_slave_tb/tc6.sv"
  `include "adn_training_26_apb3_slave_tb/tc7.sv"

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // PROCEDURALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  initial begin
    // Keep clocks idle during initial reset so TESTBENCH_SETUP parses plusargs first
    apply_reset();
    #10;
    start_clock();
    wait_pclk(2);

    repeat (`COUNT) begin
      case (`TEST)
        "tc1": tc1();
        "tc2": tc2();
        "tc3": tc3();
        "tc4": tc4();
        "tc5": tc5();
        "tc6": tc6();
        "tc7": tc7();
        "all", "default": begin
          tc1();
          tc2();
          tc3();
          tc4();
          tc5();
          tc6();
          tc7();
        end
        default: $fatal(1, "Unknown TEST=%s", `TEST);
      endcase
    end

    $finish;
  end

endmodule
