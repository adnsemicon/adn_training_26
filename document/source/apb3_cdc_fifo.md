# apb3_slave_top (APB3 CDC FIFO)

**Author:** Ashiqur Rahman Anik



## Description

`apb3_slave_top` is an APB3 slave with a register bank and two asynchronous (CDC) FIFOs in a loopback. The APB master writes data to `DOUT`. The data crosses from the 100 MHz `PCLK` domain to the 133 MHz `loop_clk_i` domain through the output FIFO, loops back into the input FIFO, and returns to the `PCLK` domain, where it is read from `DIN`.

FIFO pointers cross clock domains in Gray code through multi-flop synchronizers. The APB transfer is extended with wait states (`PREADY = 0`) when the output FIFO cannot accept a write or the input FIFO has no data to read.

## Architecture



  <img src="apb3_slave_architecture.png" alt="Architecture" width="1000">

**Data path:** APB write → `u_output_fifo` → loopback → `u_input_fifo` → APB read

| Module | Instance | Role |
|---|---|---|
| `apb3_slave_regs` | `u_apb3_slave_regs` | APB3 decode, registers, wait states and errors |
| `async_fifo` | `u_output_fifo` | Writes on `PCLK`, reads on `loop_clk_i` |
| `async_fifo` | `u_input_fifo` | Writes on `loop_clk_i`, reads on `PCLK` |

## Parameters

| Name | Type | Default | Description |
|---|---|---|---|
| `DW` | int | 16 | Data width in bits |
| `AW` | int | 2 | APB address width |
| `FIFO_ADDR_WIDTH` | int | 2 | FIFO address width; depth is 2^`FIFO_ADDR_WIDTH` (4) |

## Ports

| Name | Direction | Type | Description |
|---|---|---|---|
| `PCLK` | input | `logic` | APB clock, 100 MHz |
| `PRESETn` | input | `logic` | Asynchronous active-low reset for all blocks |
| `loop_clk_i` | input | `logic` | Loopback clock, 133 MHz |
| `PADDR` | input | `logic [AW-1:0]` | Register address (word index) |
| `PSEL` | input | `logic` | Slave select |
| `PENABLE` | input | `logic` | Marks the ACCESS phase |
| `PWRITE` | input | `logic` | 1 = write, 0 = read |
| `PWDATA` | input | `logic [DW-1:0]` | Write data |
| `PRDATA` | output | `logic [DW-1:0]` | Read data |
| `PREADY` | output | `logic` | Low inserts wait states |
| `PSLVERR` | output | `logic` | Transfer error |

## Register Map

| Address | Name | Access | Reset | Description |
|---|---|---|---|---|
| `0x0` | `CTRL` | R/W | `0x0000` | Bit 0: FIFO flush |
| `0x1` | `STAT` | RO | `0x0000` | FIFO occupancy |
| `0x2` | `DOUT` | WO | n/a | Push data into the output FIFO |
| `0x3` | `DIN` | RO | n/a | Pop data from the input FIFO |

### CTRL

| Bits | Field | Description |
|---|---|---|
| 0 | `FLUSH` | 1 holds both FIFOs in flush. Not self-clearing; write 0 to release. |
| 15:1 | Reserved | Read as 0 |

### STAT (default parameters)

| Bits | Field | Description |
|---|---|---|
| 3:0 | `TOTAL_COUNT` | `OUT_COUNT + IN_COUNT` |
| 6:4 | `OUT_COUNT` | Output FIFO occupancy |
| 9:7 | `IN_COUNT` | Input FIFO occupancy |
| 15:10 | Reserved | Read as 0 |

Counts use synchronized pointers, so they can lag or be briefly inconsistent while data is moving.

## Operation

### Wait states and errors

| Condition | Response |
|---|---|
| Write `DOUT`, output FIFO not ready | `PREADY = 0` until ready |
| Read `DIN`, no valid data | `PREADY = 0` until data arrives |
| Access `DOUT` or `DIN` in the legal direction while `FLUSH = 1` | `PSLVERR = 1` |
| Write `STAT` or `DIN` | `PSLVERR = 1` |
| Read `DOUT` | `PSLVERR = 1` |

### Flush sequence

1. Write `0x0001` to `CTRL`.
2. Keep flush set for several cycles of both clocks.
3. Write `0x0000` to `CTRL`.


## Built-in Assertions (simulation only)

| # | Check |
|---|---|
| 1 | `PENABLE` is never high without `PSEL` |
| 2 | SETUP is followed by ACCESS |
| 3 | ACCESS does not start without SETUP |
| 4 | Address, control and write data stay stable during wait states |
| 5 | `PENABLE` drops after a completed transfer |

