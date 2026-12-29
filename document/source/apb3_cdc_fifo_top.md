# apb3_cdc_fifo_top

Author: Meheerin Binta Alam Sharmi (alammeheerin@gmail.com)

## 1. Overview

`apb3_cdc_fifo_top` is an APB3 slave with a two-FIFO loopback across two clock domains. A word written to `DOUT` crosses from `pclk` to `loop_clk`, crosses back to `pclk`, and is read from `DIN`. Words come out in the order they went in.

| Property | Value |
|---|---|
| Data width | 16 bits |
| Depth of each FIFO | 4 words |
| Total capacity | 8 words |
| Clocks | `pclk` (APB), `loop_clk` (loopback), no fixed relationship |
| Reset | `presetn`, asynchronous, active low |

## 2. Block diagram
![Block diagram of apb3_cdc_fifo_top](apb3_slave_top.drawio.svg)

Both FIFOs are instances of `adn_common_cdc_fifo`, which uses Gray-coded pointers and two-stage synchronizers.

![Algorithm of apb3_cdc_fifo_top](apb3_algo.drawio.svg)

## 3. Files

| File | Purpose |
|---|---|
| `source/apb3_cdc_fifo_top.sv` | APB3 slave and FIFO integration |
| `testbench/apb3_cdc_fifo_top_tb.sv` | Self-checking testbench |
| `testbench/tests/tc_*.svh` | One file for each testcase |
| `submodule/adn_common/` | CDC FIFO and its submodules |



Submodules used: `adn_common_cdc_fifo`, `adn_common_dual_port_bram`, `adn_common_bin_to_gray`, `adn_common_gray_to_bin`, `adn_common_synchronizer`.

## 4. Parameters and ports

| Parameter | Default | Meaning |
|---|---|---|
| `STUCK_CYCLES` | 4 | `pclk` wait cycles with no possible progress before `PSLVERR` |

| Port | Direction | Width | Description |
|---|---|---|---|
| `pclk` | in | 1 | APB clock |
| `presetn` | in | 1 | Reset, active low |
| `loop_clk` | in | 1 | Loopback clock |
| `paddr` | in | 2 | Word address |
| `pwrite` | in | 1 | 1 = write, 0 = read |
| `psel` | in | 1 | Slave select |
| `penable` | in | 1 | Access phase |
| `pwdata` | in | 16 | Write data |
| `prdata` | out | 16 | Read data |
| `pready` | out | 1 | Low inserts wait states |
| `pslverr` | out | 1 | Error, valid in the completing cycle |

## 5. Register map

| Address | Name | Access | Bits | Description |
|---|---|---|---|---|
| 0x0 | `CTRL` | RW | [0] `FLUSH` | 1 holds both FIFOs in reset. Bits [15:1] read 0 |
| 0x1 | `STAT` | RO | [3:0] `COUNT` | `COUNT_IN` + `COUNT_OUT` |
| | | | [6:4] `COUNT_OUT` | Words in `u_fifo_out`, seen from `pclk` |
| | | | [9:7] `COUNT_IN` | Words in `u_fifo_in`, seen from `pclk` |
| 0x2 | `DOUT` | WO | [15:0] | Push a word |
| 0x3 | `DIN` | RO | [15:0] | Pop a word |

The counts lag while data is crossing. `COUNT_OUT` can read high but never low, and `COUNT_IN` can read low but never high. `COUNT` is exact once traffic has settled.

## 6. Behavior

### Normal transfers

- A `DOUT` write inserts wait states while `u_fifo_out` has no room.
- A `DIN` read inserts wait states until a word arrives.
- `CTRL` and `STAT` accesses have no wait states.

### Errors

| Condition | Result |
|---|---|
| Write to `STAT` or `DIN` | `PSLVERR` |
| Read from `DOUT` | `PSLVERR` |
| `DOUT` or `DIN` access while `FLUSH` = 1 | `PSLVERR` |
| `DOUT` write with all 8 slots full | `PSLVERR` after `STUCK_CYCLES`, word not stored |
| `DIN` read with nothing stored | `PSLVERR` after `STUCK_CYCLES`, `prdata` = 0 |

The last two prevent a single APB master from stalling forever.

### Flush and reset

To flush, write 1 to `CTRL`, then write 0. All stored words are discarded. `presetn` also clears both FIFOs and `CTRL`.

### Example sequence

1. Write `0x1234` to `DOUT` (address 0x2).
2. Read `DIN` (address 0x3). The read waits until the word has crossed, then returns `0x1234`.

## 7. Clock domain crossing

- Only Gray-coded pointers pass through synchronizers. Data stays in the FIFO memory and is read combinationally.
- `presetn` release must meet the usual APB timing to `pclk`. The `loop_clk` side needs no reset synchronizer here, because both FIFOs are empty at release.
- Before synthesis, add timing constraints for the crossings between `pclk` and `loop_clk`.
- The synchronizer flip-flops carry no placement attribute. On Xilinx devices, consider `ASYNC_REG`.
- Simulation does not model metastability. Run a CDC check such as Vivado `report_cdc`.

## 8. Verification

The testbench holds `presetn` low with the clocks stopped, releases it, then starts the clocks. A scoreboard queue checks data order and every `DOUT` and `DIN` error response.

| Test | What it checks |
|---|---|
| TC_001 | Reset and initial state |
| TC_002 | Single word loopback |
| TC_003 | Fill 8 slots, check `STAT`, drain |
| TC_004 | Write when full |
| TC_005 | Read when empty |
| TC_006 | Reset with data stored |
| TC_007 | Random mixed traffic |
| TC_008 | Back-to-back transfers |
| TC_009 | Refill at full, read of data in flight |
| TC_010 | Flush |
| TC_011 | Illegal accesses and reserved bits |
| TC_012 | Several clock ratios |

`TEST=TC_ALL` or `TEST=default` runs all of them.

Checks use `` `NOTE_CASE(condition, level, ("message", ...)) ``. A failure always prints. A pass prints when `level <= DEBUG`.

**Status:** the full run passed in Verilator with 4,462 checks and 0 failures. Vivado xsim results and functional coverage have not been verified.

## 9. How to run

```sh
git submodule update --init
make simulate TOP=apb3_cdc_fifo_top_tb                        # all testcases
make simulate TOP=apb3_cdc_fifo_top_tb TEST=TC_004 DEBUG=1    # one testcase, all PASS lines
make simulate TOP=apb3_cdc_fifo_top_tb VCD=1                  # waveforms
make simulate TOP=apb3_cdc_fifo_top_tb COV=1                  # coverage report
make regression                                               # every entry in regression_list
```

The waveform file is `build/apb3_cdc_fifo_top_tb.vcd`. `make regression` cleans the project and resets the submodule checkout, so commit submodule edits first.
