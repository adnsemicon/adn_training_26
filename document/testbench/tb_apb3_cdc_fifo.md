# Testbench Specification: `tb_apb3_cdc_fifo`

- **Testbench Module:** `tb_apb3_cdc_fifo`
- **DUT Top Module:** `apb3_cdc_fifo_top` (`source/apb3_cdc_fifo_top.sv`)
- **Interface & Headers:** `interface/apb3_if.sv`, `include/apb3_regs.svh`
- **Author:** Syeda Nura Nabiah (`nabiah19@gmail.com`)

---

## 1. Overview

`tb_apb3_cdc_fifo` is a linear SystemVerilog testbench acting as an APB3 master against `apb3_cdc_fifo_top`. It drives two asynchronous clock domains (`pclk` at 100 MHz and `clk2` at 33 MHz), exercises register accesses (`CTRL`, `STAT`, `DOUT`, `DIN`), verifies loopback data integrity across the TX and RX CDC FIFOs (`adn_common_cdc_fifo`, `DATA_WIDTH = 16`, `FIFO_SIZE = 2`, depth 4 each), checks error responses (`pslverr`), tests flush/reset behavior, and monitors protocol/loopback assertions.

---

## 2. Clock, Reset, and Interface Setup

| Signal / Interface | Width / Type | Role in Testbench |
| :--- | :--- | :--- |
| `pclk` | 1-bit clock | 100 MHz APB clock (`#5` half-period toggle) |
| `clk2` | 1-bit clock | 33 MHz second clock (`#15.15` half-period toggle) |
| `presetn` | 1-bit active-low | APB reset (deasserted to `1` after initial cycles) |
| `rst2_n` | 1-bit active-low | Second clock domain reset (deasserted to `1` after initial cycles) |
| `apb` (`apb3_if`) | APB3 interface | Connects `psel`, `penable`, `pwrite`, `paddr`, `pwdata`, `prdata`, `pready`, `pslverr` to `apb3_cdc_fifo_top` |

### Key Testbench Helpers
- **`xfer(wr, addr, wdata)`**: Executes setup and access phases for APB3 reads (`wr = 0`) and writes (`wr = 1`), capturing read data (`d`) and slave error (`err`).
- **`check(name, got, exp)`**: Compares actual vs. expected values, increments `errors` on mismatch, and logs `PASS` or `FAIL`.
- **`settle()`**: Waits 60 `pclk` rising edges (~600 ns) to allow data/status to propagate across the 100 MHz / 33 MHz CDC FIFOs.

---

## 3. Test Scenarios Checked

1. **Post-Reset Status:** Releases resets, lets CDC logic settle, reads `STAT` (`addr = 1`), and checks that status reads `16'h0000`.
2. **Filling 8 Words & Full Error:** Writes 8 words (`16'hA000`–`16'hA007`) to `DOUT` (`addr = 2`) in two batches of 4 with `settle()` intervals, checks `STAT` (`16'h0248`), and performs an extra `DOUT` write expecting `pslverr = 1`.
3. **Ordered Readback & Empty Error:** Pops all 8 words from `DIN` (`addr = 3`) in order, checks each value against `16'hA000 + i`, and performs an extra `DIN` read expecting `pslverr = 1` (and `0` data).
4. **Flush, WARL `CTRL`, and Read-Only `STAT`:**
   - Writes two words (`16'h1111`, `16'h2222`) to `DOUT` and settles.
   - Writes `16'hFFFF` to `CTRL` (`addr = 0`) to trigger flush and checks WARL read-back (`16'h0001`).
   - Checks `STAT` reads `16'h0000` during flush and a `DOUT` write (`16'h3333`) asserts `pslverr = 1`.
   - Clears `CTRL` (`16'h0000`), settles, and verifies `STAT` ignores writes (`16'hFFFF` -> reads `16'h0000`).
5. **Post-Flush Operation:** Writes `16'h1234` to `DOUT`, settles, reads back `16'h1234` from `DIN`, and verifies final pass/fail count (`ALL TESTS PASSED` when `errors == 0`).

---

## 4. Assertions Monitored

- **APB3 protocol assertions (`apb3_if.sv`):** `a_setup_access`, `a_stable`, `a_enable`.
- **Loopback stability assertion (`tb_apb3_cdc_fifo.sv`):** `a_lb_stable` — checks that `dut.lb_data` remains stable on `posedge clk2` while `dut.lb_valid && !dut.lb_ready` (disabled when `!dut.fifo_ok`).

---

## Result of Verificaion
![Testbench Terminal Output](tb_apb3.png)

## 5. How to Run Simulation

From the project folder in the VS Code terminal:

```bash
source /tools/Xilinx/Vivado/2024.1/settings64.sh   # adjust path and version if needed
sh run_vivado.sh