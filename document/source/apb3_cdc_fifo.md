# Functional Specification: APB3 Loopback with Two CDC FIFOs

## Author: Syeda Nura Nabiah (nabiah19@gmail.com)
## Module: apb3_cdc_fifo.sv



##
##



# APB3 CDC FIFO Loopback

An APB3 slave that sends data from `pclk` to `clk2` through one CDC FIFO, loops it back, and returns it through a second.

Diagram: [apb3_cdc_fifo.drawio](apb3_cdc_fifo.drawio)

## Files
| File | Content |
|---|---|
| source/apb3_cdc_top.sv | Registers, FIFOs, loopback, flush |
| include/apb3_regs.svh | Register addresses |
| interface/apb3_if.sv | APB3 interface and protocol assertions |
| testbench/tb_apb3_cdc.sv | Linear testbench |
| files.f, run_vivado.sh | Vivado simulation |

## Top ports
| Port | Direction | Width | Description |
|---|---|---|---|
| pclk, presetn | in | 1 | APB clock (100 MHz), active-low reset |
| clk2, rst2_n | in | 1 | Second clock (33 MHz), active-low reset |
| psel, penable, pwrite | in | 1 | APB control |
| paddr | in | 2 | Register address |
| pwdata | in | 16 | Write data |
| prdata | out | 16 | Read data |
| pready | out | 1 | Always 1 |
| pslverr | out | 1 | Transfer error |

## Registers
| Address | Name | Access | Bits |
|---|---|---|---|
| 0 | CTRL | RW | [0] flush |
| 1 | STAT | RO | [3:0] count, [6:4] count_out, [9:7] count_in |
| 2 | DOUT | WO | [15:0] push to TX FIFO |
| 3 | DIN | RO | [15:0] pop from RX FIFO |

`pslverr` is raised for a DOUT write when TX is full, a DIN read when RX is empty, or either one while the FIFOs are in reset.

## Submodule
Two instances of `adn_common_cdc_fifo` (`DATA_WIDTH = 16`, `FIFO_SIZE = 2`, depth 4).

| FIFO pin | u_tx | u_rx |
|---|---|---|
| data_in_i | pwdata | lb_data |
| data_in_valid_i | push | lb_valid |
| data_in_ready_o | wr_ready | lb_ready |
| data_in_clk_i | pclk | clk2 |
| data_in_count_o | count_out | unused |
| data_out_o | lb_data | rd_data |
| data_out_valid_o | lb_valid | rd_valid |
| data_out_ready_i | lb_ready | pop |
| data_out_clk_i | clk2 | pclk |
| data_out_count_o | unused | count_in |
| data_in_arst_ni, data_out_arst_ni | fifo_ok | fifo_ok |

`count = count_out + count_in` (0 to 8). It can be briefly inexact while data crosses clocks.

## Reset and flush
The FIFO has no flush port. `arst_n = presetn & rst2_n & ~flush` resets the FIFOs. Release passes through two `adn_common_synchronizer` stages (clk2, then pclk) to produce `fifo_ok`. Write `CTRL = 0` to end a flush and allow a few cycles before new traffic.

## Assertions
| Name | Check |
|---|---|
| a_setup_access | Access phase follows setup |
| a_stable | Address, control, write data stay stable |
| a_enable | penable only with psel |
| a_lb_stable | Loopback data holds while stalled |

## Testbench
Covers reset status, 8-word fill and ordered readback, full and empty errors, flush, CTRL WARL, read-only STAT, and data after flush.

## Simulation
```bash
sh run_vivado.sh
```
Expected: `ALL TESTS PASSED`.

## Assumptions
16-bit APB data, 33 MHz second clock, register order 0 to 3.