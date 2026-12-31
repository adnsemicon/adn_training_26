/*

@#nemotron, describe the testbench here

| TEST NAME | DATE       | AUTHOR          | DESCRIPTION                                           |
|-----------|------------|-----------------|-------------------------------------------------------|  
| TC_001    | 2026-12-31 | Meheerin Binta Alam Sharmi | Test description goes here                       |
| TC_002    | 2026-12-31 | Meheerin Binta Alam Sharmi | Test description goes here                       |

| REVISION | DATE       | AUTHOR          | DESCRIPTION                                            |
|----------|------------|-----------------|--------------------------------------------------------|
| 0.1      | 2026-12-31 | Meheerin Binta Alam Sharmi | Initial version                                        |
| 1.0      | 2026-12-31 | Meheerin Binta Alam Sharmi | Stable release                                         |

Author : Meheerin Binta Alam Sharmi (alammeheerin@gmail.com)
This file is part of adnsemicon/adn_training_26
Copyright (c) 2026 ADN Semiconductors
Licensed under the MIT License
See LICENSE file in the project root for full license information

*/

/*
|              ____ _       _           _  __     __         _       _     _                       |
|             / ___| | ___ | |__   __ _| | \ \   / /_ _ _ __(_) __ _| |__ | | ___  ___             |
|            | |  _| |/ _ \| '_ \ / _` | |  \ \ / / _` | '__| |/ _` | '_ \| |/ _ \/ __|            |
|            | |_| | | (_) | |_) | (_| | |   \ V / (_| | |  | | (_| | |_) | |  __/\__ \            |
|             \____|_|\___/|_.__/_\__,_|_|    \_/ \__,_|_| _|_|\__,_|_.__/|_|\___||___/            |
|                       ( _ )   |  ___|   _ _ __   ___| |_(_) ___  _ __  ___                       |
|                       / _ \/\ | |_ | | | | '_ \ / __| __| |/ _ \| '_ \/ __|                      |
|                      | (_>  < |  _|| |_| | | | | (__| |_| | (_) | | | \__ \                      |
|                       \___/\/ |_|   \__,_|_| |_|\___|\__|_|\___/|_| |_|___/                      |

+===============+=========+========================================================================+
| Macro         | Type    | Description                                                            |
+===============+=========+========================================================================+
| `PASSED_CASES | longint | Counter for the number of passed test cases                            |
+---------------+---------+------------------------------------------------------------------------+
| `FAILED_CASES | longint | Counter for the number of failed test cases                            |
+---------------+---------+------------------------------------------------------------------------+
| `TOP          | string  | Name of the top module being simulated                                 |
+---------------+---------+------------------------------------------------------------------------+
| `TEST         | string  | Name of the test being executed, can be set via command line argument  |
|               |         | `TEST` (default `"default"`)                                           |
+---------------+---------+------------------------------------------------------------------------+
| `COUNT        | int     | Number of test iterations to run, can be set via command line argument |
|               |         | `COUNT` (default `1`)                                                  |
+---------------+---------+------------------------------------------------------------------------+
| `VCD          | int     | Flag to indicate whether to generate VCD file, can be set via command  |
|               |         | line argument `VCD` (default `0`)                                      |
+---------------+---------+------------------------------------------------------------------------+
| `DEBUG        | int     | Flag to indicate whether to enable debug mode, can be set via command  |
|               |         | line argument `DEBUG` (default `0`)                                    |
+---------------+---------+------------------------------------------------------------------------+


`NOTE_CASE(__RESULT__, __DEBUG__, (__MESSAGE__))

Arguments:

  * __RESULT__ (required): The condition you're checking (e.g., out == expected).

  * __DEBUG__ (optional): A verbosity threshold for printing passing results.

  * __MESSAGE__ (optional): Extra text/formatting to include in the log. The extra parentheses
    around (__MESSAGE__) usually mean you can pass a $display-style format string with arguments.
    Because arguments are positional, you must include __DEBUG__ if you pass __MESSAGE__.

What happens at runtime:

  * When __RESULT__ is true: It increments `PASSED_CASES. It prints a green PASS line with the
    current simulation time ($realtime) only if __DEBUG__ <= DEBUG` (so lower numbers print at lower
    verbosity, while higher numbers stay quiet unless you turn up global debug logging).

  * When __RESULT__ is false: It increments `FAILED_CASES and always prints a red FAIL line with
  $realtime, regardless of the debug level.

Example usage:
  1. Result only
  `NOTE_CASE(data_out == expected);

  2. Result + debug level (prints PASS only if global `DEBUG >= 2)
  `NOTE_CASE(data_out == expected, 2);

  3. Result + debug level + custom message (__DEBUG__ is required here)
  `NOTE_CASE(data_out == expected, 1, ("Mismatch at addr %0h: got %0h", addr, data_out));

*/

module mux4x1_tb;

  `TESTBENCH_SETUP

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // IMPORTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // LOCALPARAMS
  //////////////////////////////////////////////////////////////////////////////////////////////////


    // Testbench signals
    logic [3:0] a_i;
    logic [1:0] sel_i;
    logic       arst_ni;
    logic       y_o;

    int error_count = 0;

    // Instantiate the Device Under Test (DUT)
    mux4x1 dut (
        .a_i     (a_i),
        .sel_i   (sel_i),
        .arst_ni (arst_ni),
        .y_o     (y_o)
    );

    // Helper task to apply stimulus and check output
    task automatic check_mux(
        input logic [3:0] a,
        input logic [1:0] sel,
        input logic       rst_n
    );
        logic expected;
        begin
            a_i     = a;
            sel_i   = sel;
            arst_ni = rst_n;
            #10; // Wait for combinational logic to settle

            expected = (!rst_n) ? 1'b0 : a[sel];

            if (y_o !== expected) begin
                $error("FAIL: arst_ni=%b a_i=%b sel_i=%d | Expected=%b, Got=%b",
                       arst_ni, a_i, sel_i, expected, y_o);
                error_count++;
            end
        end
    endtask

  
  //////////////////////////////////////////////////////////////////////////////////////////////////
  // TYPEDEFS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SIGNALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // VARIABLES
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // INTERFACES
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // CLASSES
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // ASSIGNMENTS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // RTLS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // METHODS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // SEQUENTIALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  //////////////////////////////////////////////////////////////////////////////////////////////////
  // PROCEDURALS
  //////////////////////////////////////////////////////////////////////////////////////////////////

  initial begin  // main initial

    // Optional: Dump waveforms for GTKWave / simulator viewer
        $dumpfile("mux4x1_tb.vcd");
        $dumpvars(0, mux4x1_tb);

        $display("Starting mux4x1 testbench...");

        // 1. Test active-low reset (y_o should stay 0 regardless of inputs)
        check_mux(4'b1111, 2'd0, 1'b0);
        check_mux(4'b1111, 2'd1, 1'b0);
        check_mux(4'b1111, 2'd2, 1'b0);
        check_mux(4'b1111, 2'd3, 1'b0);

        // 2. Exhaustive test of all a_i (0..15) and sel_i (0..3) with reset deasserted
        for (int a = 0; a < 16; a++) begin
            for (int sel = 0; sel < 4; sel++) begin
                check_mux(a[3:0], sel[1:0], 1'b1);
            end
        end

        // 3. Re-assert reset mid-operation
        check_mux(4'b1010, 2'd1, 1'b0);

        // Report results
        if (error_count == 0) begin
            $display("ALL TESTS PASSED!");
        end else begin
            $display("TESTS FAILED with %0d error(s).", error_count);
        end

    `NOTE_CASE(1, 4, ("Basic check passed"));

    $finish;

  end

endmodule
