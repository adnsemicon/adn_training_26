# Functional Specification: APB3 Loopback with Two CDC FIFOs

## Author: Syeda Nura Nabiah (nabiah19@gmail.com)
## Module: apb3_cdc_fifo.sv



##
##



Diagram: [apb3_cdc_fifo.drawio](apb3_cdc_fifo.drawio)

## Clocks and resets
| Domain | Clock | Reset | Used by |
|---|---|---|---|
| PCLK | pclk, 100 MHz | presetn | Register IF, TX write side, RX read side |
| CLK2 | clk2, 33 MHz | rst2_n | TX read side, RX write side |

## APB3 Master ↔ Register IF
| Pin | Driven by | Meaning |
|---|---|---|
| psel | Master | Slave select |
| penable | Master | Access phase |
| pwrite | Master | 1 write, 0 read |
| paddr[1:0] | Master | Register select |
| pwdata[15:0] | Master | Write data |
| prdata[15:0] | Register IF | Read data |
| pready | Register IF | Transfer complete |
| pslverr | Register IF | Transfer error |

## Register IF ↔ FIFOs
| Register IF pin | FIFO pin | Direction |
|---|---|---|
| wr_data[15:0] | TX wr_data | IF → TX |
| wr_valid | TX wr_valid | IF → TX |
| wr_ready | TX wr_ready | TX → IF |
| count_out[2:0] | TX wr_count | TX → IF |
| flush | TX flush, RX flush | IF → both |
| rd_data[15:0] | RX rd_data | RX → IF |
| rd_valid | RX rd_valid | RX → IF |
| rd_ready | RX rd_ready | IF → RX |
| count_in[2:0] | RX rd_count | RX → IF |

## Loopback (CLK2)
| TX pin | RX pin | Direction |
|---|---|---|
| rd_data[15:0] | wr_data | TX → RX |
| rd_valid | wr_valid | TX → RX |
| rd_ready | wr_ready | RX → TX |

A word moves on a clock edge where valid and ready are both 1.

## Registers
| paddr | Name | Access | Bits |
|---|---|---|---|
| 0 | CTRL | RW | [0] flush |
| 1 | STAT | RO | [3:0] count, [6:4] count_out, [9:7] count_in |
| 2 | DOUT | WO | [15:0] write to TX FIFO |
| 3 | DIN | RO | [15:0] read from RX FIFO |

WARL: write any value, read back a legal one. count = count_out + count_in (0 to 8).

## FIFOs
Two CDC FIFOs, 4 words × 16 bits each, using Gray-coded pointers and 2-flop synchronizers. Flush is synchronized into CLK2 and clears both sides.

## Data path
pwdata → DOUT → TX FIFO → loopback → RX FIFO → DIN → prdata

## Assumptions to confirm
- Data width is 16 (the notebook also shows 32).
- The second clock is 33 MHz.
- AW = 2 is the FIFO/register address width.
- Register order 0 to 3, and pslverr on a full write or empty read, are design choices.