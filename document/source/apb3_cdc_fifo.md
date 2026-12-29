# Functional Specification: APB3 Loopback with Two CDC FIFOs

## Author: Syeda Nura Nabiah (nabiah19@gmail.com)
## Module: apb3_cdc_fifo.sv



##
##




## 1. Overview
`apb3_cdc_fifo_top` is an APB3 slave. Data written to `DOUT` crosses from `pclk` to `clk2` through a TX CDC FIFO, loops back, returns through an RX CDC FIFO, and is read from `DIN`.



----------------------------
## Architecture- Block Diagram
![Architecture](apb3_cdc_fifo.svg)----------------------------

## 2. Ports
| Port | Dir | Width | Description |
|---|---|---|---|
| pclk | in | 1 | APB clock, 100 MHz in the testbench |
| presetn | in | 1 | APB reset, active low |
| clk2 | in | 1 | Second clock, 33 MHz in the testbench |
| rst2_n | in | 1 | Second reset, active low |
| psel, penable, pwrite | in | 1 | APB control |
| paddr | in | 2 | Register address |
| pwdata | in | 16 | Write data |
| prdata | out | 16 | Read data |
| pready | out | 1 | Always 1 (no wait states) |
| pslverr | out | 1 | Transfer error |

## 3. Registers
| paddr | Name | Access | Bits |
|---|---|---|---|
| 0 | CTRL | RW | [0] flush; other bits read 0 |
| 1 | STAT | RO | [3:0] count, [6:4] count_out, [9:7] count_in |
| 2 | DOUT | WO | [15:0] push to TX FIFO; reads 0 |
| 3 | DIN | RO | [15:0] pop from RX FIFO |

Writes to STAT and DIN are ignored. `count = count_out + count_in` (0 to 8) and can be briefly inexact while data crosses clocks.

## 4. Errors
`pslverr = 1` in the access phase for:
- a DOUT write when the TX FIFO is full or `fifo_ok = 0`
- a DIN read when the RX FIFO is empty or `fifo_ok = 0` (returns 0)

## 5. FIFOs
Two instances of `adn_common_cdc_fifo` from the submodule, with `DATA_WIDTH = 16` and `FIFO_SIZE = 2` (depth 4 each).

| Instance | Write clock | Read clock | Count used |
|---|---|---|---|
| u_tx | pclk | clk2 | data_in_count_o → count_out |
| u_rx | clk2 | pclk | data_out_count_o → count_in |

The loopback connects the u_tx output to the u_rx input with a valid/ready handshake.

## 6. Reset and flush
The FIFO has no flush port, so flush uses its reset pins.

1. `arst_n = presetn & rst2_n & ~flush`
2. `u_sync_clk2` (2 flip-flops) produces `clk2_ok`.
3. `u_sync_pclk` (2 flip-flops) produces `fifo_ok`.

`fifo_ok` falls immediately and rises after both clocks have seen the release. Write `CTRL = 0` to end a flush. `STAT` reads 0 while the FIFOs are empty.

## 7. Verification
Assertions: `a_setup_access`, `a_stable`, `a_enable` (in `apb3_if.sv`) and `a_lb_stable` (in the testbench).

The linear testbench checks reset status, filling 8 words, ordered readback, full and empty errors, flush, CTRL read-back, read-only STAT and data after flush.
## Result of Verificaion
![Testbench Terminal Output](tb_apb3.png)
## 8. Files and simulation
| File | Content |
|---|---|
| source/apb3_cdc_fifo_top.sv | Top module |
| include/apb3_regs.svh | Register addresses |
| interface/apb3_if.sv | APB3 interface |
| testbench/tb_apb3_cdc_fifo.sv | Testbench |
| files.f | Source list |
| run_vivado.sh | Vivado simulation script |

Simulator: Vivado (xsim), run from the VS Code terminal in the project folder.

```bash
source /tools/Xilinx/Vivado/2024.1/settings64.sh   # adjust path and version
sh run_vivado.sh
```

The script runs `xvlog`, `xelab` and `xsim`. Expected last test message: `ALL TESTS PASSED`.

## 9. Assumptions and limitations
- 16-bit APB data, 33 MHz second clock and register order 0 to 3 are assumed.
- `fifo_ok` is released in the pclk domain, so its release is not synchronous to clk2. No data should be in flight at that moment.
- CDC timing constraints are not included.