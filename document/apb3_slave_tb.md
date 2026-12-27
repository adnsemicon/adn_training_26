# APB3 Dual-CDC FIFO Loopback Slave Testbench

## Document Information

| Field | Value |
| :--- | :--- |
| DUT Name | `adn_training_26_apb3_slave_top` |
| Design Type | Dual-Clock APB3 Slave with Dual CDC FIFO Loopback |
| Verification Level | Directed Module-Level Simulation |
| Language | SystemVerilog |
| Verification Style | Modular Self-Checking Testbench (`tc1.sv`–`tc7.sv`) |

## Target DUT Description

### RTL Interface

```systemverilog
module adn_training_26_apb3_slave_top #(
    parameter int ADDR_WIDTH,
    parameter int DATA_WIDTH,
    parameter int FIFO_SIZE,
    parameter int SYNC_STAGES
) (
    input  logic                  pclk,
    input  logic                  presetn,
    input  logic [ADDR_WIDTH-1:0] paddr,
    input  logic                  pwrite,
    input  logic                  psel,
    input  logic                  penable,
    input  logic [DATA_WIDTH-1:0] pwdata,
    output logic [DATA_WIDTH-1:0] prdata,
    output logic                  pready,
    output logic                  pslverr,

    input  logic                  clk_133,
    input  logic                  rst_133_n
);
```

### Port Definitions

| Port | Direction | Width | Domain | Description |
| :--- | :---: | :---: | :---: | :--- |
| `pclk` | Input | `1` | 100 MHz | APB3 bus clock (`#5.0` half-period in TB). |
| `presetn` | Input | `1` | 100 MHz | Active-low reset for the APB3 register domain and 100 MHz `adn_common_cdc_fifo` endpoints. |
| `paddr` | Input | `ADDR_WIDTH` | 100 MHz | Word address selecting `CTRL` (`0x0`), `STAT` (`0x1`), `DOUT` (`0x2`), or `DIN` (`0x3`). |
| `pwrite` | Input | `1` | 100 MHz | Transfer direction (`1` = write, `0` = read). |
| `psel` | Input | `1` | 100 MHz | APB3 slave select signal. |
| `penable` | Input | `1` | 100 MHz | APB3 `ACCESS` phase enable strobe. |
| `pwdata` | Input | `DATA_WIDTH` | 100 MHz | Write data payload driven by the APB3 master. |
| `prdata` | Output | `DATA_WIDTH` | 100 MHz | Read data payload returned to the APB3 master. |
| `pready` | Output | `1` | 100 MHz | Ready/wait-state handshake (`0` stalls full `DOUT` write or empty `DIN` read). |
| `pslverr` | Output | `1` | 100 MHz | Error response (`1` on RO write to `STAT`/`DIN` or WO read from `DOUT`). |
| `clk_133` | Input | `1` | 133 MHz | Loopback domain clock (`#3.75` half-period in TB, 133.33 MHz). |
| `rst_133_n` | Input | `1` | 133 MHz | Active-low reset for `adn_common_synchronizer` and 133 MHz `adn_common_cdc_fifo` endpoints. |

### Parameter Definitions

The RTL declares all parameters as `parameter int` without hardcoded defaults. The testbench instantiates `adn_training_26_apb3_slave_top` with the values below:

| Parameter | Type | TB Value | Description |
| :--- | :---: | :---: | :--- |
| `ADDR_WIDTH` | `int` | `2` | 2-bit register word address width (`0x0`–`0x3`). |
| `DATA_WIDTH` | `int` | `16` | APB3 register and `adn_common_cdc_fifo` data word width. |
| `FIFO_SIZE` | `int` | `2` | Log2 of each `adn_common_cdc_fifo` depth (`2^2 = 4` entries). |
| `SYNC_STAGES` | `int` | `2` | Number of flip-flop stages in `adn_common_synchronizer` and inside each `adn_common_cdc_fifo`. |

## Functional Description

### Overview

`adn_training_26_apb3_slave_top` decodes standard APB3 register accesses in the 100 MHz `pclk` domain for four 16-bit registers: `CTRL` (`0x0`, `RW`), `STAT` (`0x1`, `RO`), `DOUT` (`0x2`, `WO`), and `DIN` (`0x3`, `RO`). Words written to `DOUT` enter the depth-4 `adn_common_cdc_fifo` (`u_fifo_out`, 100 → 133 MHz), cross directly through a 133 MHz ready-valid loopback (`lb_data`, `lb_valid`, `lb_ready`) into the depth-4 `adn_common_cdc_fifo` (`u_fifo_in`, 133 → 100 MHz), and are read back from `DIN`. Reserved bits in `CTRL` (`[15:1]`) and `STAT` (`[15:10]`) follow `WARL` behavior (always reading `0`). Illegal writes to `STAT`/`DIN` and reads from `DOUT` assert `pslverr = 1`. Full `DOUT` writes and empty `DIN` reads insert `pready = 0` wait states. Asserting level-sensitive `CTRL[0]` (`FLUSH`) resets both `adn_common_cdc_fifo` instances (synchronized to `clk_133` via `adn_common_synchronizer`).

## Verification Environment

- **Interface (`interface/adn_training_26_apb3_if.sv`):** Parameterized `adn_training_26_apb3_if #(ADDR_WIDTH, DATA_WIDTH)` providing `master`/`slave` modports and `reset_bus()`, `transfer()`, `write()`, and `read()` tasks waiting on `@(posedge pclk iff pready)`.
- **Testbench Framework (`.github/__TESTBENCH__.sv`):** Compiled with the testbench to supply the `` `TESTBENCH_SETUP `` and `` `NOTE_CASE `` macros backed by the `TESTBENCH_CONTROL` package.
  - `` `TESTBENCH_SETUP `` parses `+TEST` (default `"default"`), `+COUNT` (default `1`), `+VCD` (default `0`), and `+DEBUG` (default `0`) plusargs, configures `$timeformat(-9, 0, "ns")`, optionally writes `<TOP>.vcd` when `VCD` is non-zero, and prints the final pass/fail summary and `TEST PASSED` / `TEST FAILED` status in a `final` block (also sampling `test_report_group`).
  - `` `NOTE_CASE(result, debug_level, message) `` tracks `passed_cases` / `failed_cases`. All checks in `tc1.sv`–`tc7.sv` use debug level `1` (`DEBUG=0` suppresses per-case `PASS` lines; `DEBUG=1` prints every `PASS` line; `FAIL` lines are always printed).
- **Top Testbench (`testbench/adn_training_26_apb3_slave_tb.sv`):** Uses `` `TESTBENCH_SETUP ``, instantiates `adn_training_26_apb3_if #(2, 16)` and `adn_training_26_apb3_slave_top #(2, 16, 2, 2)`. Calls `apply_reset()` to hold both clocks low during active-low reset (`presetn = 0`, `rst_133_n = 0`, `apb_if.reset_bus()`), waits `#20` and releases reset, waits `#10` so `` `TESTBENCH_SETUP `` parses plusargs first, then launches `pclk` and `clk_133` via `fork ... join_none` inside `start_clock()` and calls `wait_pclk(2)`. Provides common tasks: `start_clock`, `apply_reset`, and `wait_pclk`.
- **Modular Test Cases (`testbench/adn_training_26_apb3_slave_tb/tc1.sv`–`tc7.sv`):** Included directly into `adn_training_26_apb3_slave_tb.sv` and executed `repeat (`COUNT)` according to `` `TEST `` (`"all"` and `"default"` run `tc1()` through `tc7()` sequentially; unknown names fail with `$fatal`).

## Test Cases Summary

| Test ID | Testcase Name | Verification Goal / Description | Checks | Command to Run | Expected Status |
| :--- | :--- | :--- | :---: | :--- | :---: |
| `TC1` | Reset Defaults | Reads `CTRL` (`0x0`) and `STAT` (`0x1`) after reset; checks both return `0x0000` with `err = 0`. | 2 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc1` | PASS (2/2) |
| `TC2` | WARL CTRL/STAT | Writes `0xFFFE` to `CTRL` (`err = 0`, reads back `0x0000`); writes `0xFFFF` to `STAT` (`err = 1`, `STAT` unchanged at `0x0000`). | 4 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc2` | PASS (4/4) |
| `TC3` | RO/WO Access Violations | Writes to `STAT` and `DIN`, reads from `DOUT`; verifies `pslverr = 1` on all three and `DOUT` read returns `0x0000`. | 4 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc3` | PASS (4/4) |
| `TC4` | Single-Word Loopback | Writes `0x55AA` to `DOUT`, waits for 133 MHz loopback + CDC sync, checks `STAT = 0x0081`, reads `DIN = 0x55AA`, checks `STAT = 0x0000`. | 4 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc4` | PASS (4/4) |
| `TC5` | 4-Word Burst Loopback | Writes `0xA001`–`0xA004` to `DOUT`, waits for loopback, checks `STAT = 0x0204`, reads 4 words from `DIN` in order, checks `STAT = 0x0000`. | 10 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc5` | PASS (10/10) |
| `TC6` | Wait-State Stall (`pready=0`) | Writes `0xC601` to `DOUT` and immediately reads `DIN` under `fork/join`; verifies `pready = 0` stall cycles > 0 and clean completion (`0xC601`, `err = 0`). | 3 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc6` | PASS (3/3) |
| `TC7` | Level-Sensitive `FLUSH` | Pushes words, sets `CTRL[0] = 1`, checks `CTRL = 0x0001` and `STAT = 0x0000` after CDC sync, clears `CTRL[0] = 0`, and verifies `0xE007` loopback recovery. | 7 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc7` | PASS (7/7) |
| `ALL` | Full Regression Suite | Executes `tc1` through `tc7` sequentially in a single `xsim` run (`TEST=all` or `TEST=default`). | 34 | `make simulate TOP=adn_training_26_apb3_slave_tb TEST=all` | PASS (34/34) |

## Simulation Commands

Run individual tests or the full suite with Vivado `xsim` (`TOP` is required in `Makefile`; `TEST` defaults to `default`, which runs `tc1`–`tc7`; simulation passes `--testplusarg TEST=$(TEST)`, `COUNT`, `VCD`, and `DEBUG`; set `VCD=1` to dump `build/adn_training_26_apb3_slave_tb.vcd` and open GTKWave, and `DEBUG=1` to print per-case `PASS` lines):

```bash
# Run full suite (TEST=default and TEST=all both execute tc1..tc7)
make simulate TOP=adn_training_26_apb3_slave_tb TEST=all
make simulate TOP=adn_training_26_apb3_slave_tb TEST=all DEBUG=1

# Run an individual test case (tc1..tc7)
make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc1
make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc4

# Remove generated build/ directory and simulation artifacts
make clean
```

Expected final summary lines:

```text
PASSED CASES: 34, FAILED CASES: 0
TEST PASSED
```
