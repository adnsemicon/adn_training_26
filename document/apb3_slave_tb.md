# APB3 Slave Testbench (`adn_training_26_apb3_slave_tb`)

Directed, self-checking SystemVerilog testbench for `adn_training_26_apb3_slave_top` (100 MHz `pclk` APB3 domain ↔ 133 MHz `clk_133` loopback domain via two `adn_common_cdc_fifo` instances and `adn_common_synchronizer`).

## Setup

| Item | Path / Value |
| :--- | :--- |
| DUT | `source/adn_training_26_apb3_slave_top.sv` (`ADDR_WIDTH=2`, `DATA_WIDTH=16`, `FIFO_SIZE=2`, `SYNC_STAGES=2`) |
| Interface | `interface/adn_training_26_apb3_if.sv` (`reset_bus`, `transfer`, `write`, `read`) |
| Framework | `.github/__TESTBENCH__.sv` (`` `TESTBENCH_SETUP ``, `` `NOTE_CASE ``) |
| Testbench | `testbench/adn_training_26_apb3_slave_tb.sv` |
| Tests | `testbench/adn_training_26_apb3_slave_tb/tc1.sv`–`tc7.sv` |

- `apply_reset()` holds both clocks low while `presetn=0` and `rst_133_n=0`, releases reset, then `start_clock()` starts `pclk` (100 MHz) and `clk_133` (133.33 MHz).
- `` `NOTE_CASE `` uses debug level `1` across all tests: `DEBUG=0` prints only `FAIL` lines; `DEBUG=1` prints every `PASS` and `FAIL` line.
- For full port and register details, see [apb3_slave.md](apb3_slave.md) and [APB3_SLAVE_REGISTERS.md](APB3_SLAVE_REGISTERS.md).

## Test Cases

| Test | Name | What It Checks | Checks | Status |
| :--- | :--- | :--- | :---: | :---: |
| `tc1` | Reset Defaults | `CTRL` and `STAT` read `0x0000` with `err=0` after reset. | 2 | PASS |
| `tc2` | WARL CTRL/STAT | `CTRL=0xFFFE` accepted and reads `0x0000`; `STAT=0xFFFF` flags `pslverr=1` and stays `0x0000`. | 4 | PASS |
| `tc3` | Access Violations | Write to `STAT`/`DIN` and read from `DOUT` flag `pslverr=1` (`DOUT` reads `0x0000`). | 4 | PASS |
| `tc4` | Single-Word Loopback | Write `0x55AA` to `DOUT` → `STAT=0x0081` → read `DIN=0x55AA` → `STAT=0x0000`. | 4 | PASS |
| `tc5` | 4-Word Burst | Write `0xA001`–`0xA004` → `STAT=0x0204` → read all 4 in order → `STAT=0x0000`. | 10 | PASS |
| `tc6` | Wait-State Stall | Immediate `DIN` read after `DOUT=0xC601` stalls (`pready=0`) then completes cleanly. | 3 | PASS |
| `tc7` | Level-Sensitive FLUSH | Set `CTRL[0]=1` to clear FIFOs (`STAT=0x0000`), clear `CTRL[0]=0`, verify `0xE007` loopback. | 7 | PASS |
| `all` | Full Regression | Runs `tc1`–`tc7` sequentially (`TEST=all` or `TEST=default`). | 34 | PASS |

## How to Run

```bash
# Run all tests (quiet summary)
make simulate TOP=adn_training_26_apb3_slave_tb TEST=all

# Run all tests and print every PASS/FAIL line
make simulate TOP=adn_training_26_apb3_slave_tb TEST=all DEBUG=1

# Run a single test (tc1..tc7)
make simulate TOP=adn_training_26_apb3_slave_tb TEST=tc4 DEBUG=1

# View waveform (Vivado GUI or GTKWave)
make simulate TOP=adn_training_26_apb3_slave_tb TEST=all GUI=1
make simulate TOP=adn_training_26_apb3_slave_tb TEST=all VCD=1

# Clean build artifacts
make clean
```

Expected output:

```text
PASSED CASES: 34, FAILED CASES: 0
TEST PASSED
```
