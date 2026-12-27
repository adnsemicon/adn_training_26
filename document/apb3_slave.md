# APB3 Dual-CDC FIFO Loopback Slave
**Architectural & Functional Specification Proposal**

**Author:** Shantanu Paul  
**Module Name:** `adn_training_26_apb3_slave_top`  

---

## 1. Project Overview

The **`adn_training_26_apb3_slave_top`** is a parameterized APB3 slave peripheral operating in a **100 MHz** register domain (`pclk`) and coupled to a **133 MHz** loopback domain (`clk_133`) through two depth-4, 16-bit **`adn_common_cdc_fifo`** asynchronous FIFO instances reused from `submodule/adn_common`.

Data written to the `DOUT` register enters `u_fifo_out` (`adn_common_cdc_fifo`), crosses into the 133 MHz clock domain, passes through a ready-valid loopback path into `u_fifo_in` (`adn_common_cdc_fifo`), and crosses back into the 100 MHz domain where it is read from the `DIN` register. A control register (`CTRL`) provides level-sensitive flush control for both FIFOs, while a status register (`STAT`) exposes per-FIFO and combined occupancy counts.

### Key Features:
- **APB3 Compliant Slave Interface:** Standard AMBA APB3 register interface (`paddr`, `pwrite`, `psel`, `penable`, `pwdata`, `prdata`, `pready`, `pslverr`) with no APB4-only signals (`pstrb`/`pprot`).
- **Dual-CDC FIFO Loopback:** Two depth-4, 16-bit `adn_common_cdc_fifo` instances (`u_fifo_out`: 100 MHz → 133 MHz; `u_fifo_in`: 133 MHz → 100 MHz) reused directly from `submodule/adn_common`.
- **Independent Clock & Reset Domains:** Separate active-low resets (`presetn` for 100 MHz APB3 domain, `rst_133_n` for 133 MHz loopback domain) preserve domain isolation.
- **Hardware Backpressure & Error Reporting:** Inserts APB3 wait states (`pready = 0`) on a full `DOUT` write or empty `DIN` read, and asserts `pslverr = 1` on RO/WO access violations.
- **16-Bit Register Map with WARL Reserved Bits:** Four 16-bit registers (`CTRL`, `STAT`, `DOUT`, `DIN`) at 2-bit word addresses `0x0`–`0x3`; unused/reserved bits follow Write Any Read Legal (`WARL`) behavior and always read `0`.
- **Occupancy Visibility & Flush Control:** Real-time `COUNT_OUT` (0–4), `COUNT_IN` (0–4), and total `COUNT` (0–8) monitoring in `STAT`, plus level-sensitive `CTRL.FLUSH` clearing both CDC FIFOs (synchronized into `clk_133` via `adn_common_synchronizer`).

### Repository Directory Structure
```text
adn_training_26/
├── document/
│   ├── apb3_slave.md
│   ├── APB3_SLAVE_REGISTERS.md
│   ├── apb3_slave_tb.md
│   ├── apb3_slave_architecture.svg
│   └── apb3_slave_architecture.drawio
├── interface/
│   └── adn_training_26_apb3_if.sv
├── source/
│   ├── adn_training_26_apb3_slave_top.sv
│   └── adn_training_26_apb3_reg_if.sv
├── submodule/
│   └── adn_common/
│       └── source/
│           ├── adn_common_cdc_fifo.sv
│           ├── adn_common_synchronizer.sv
│           ├── adn_common_bin_to_gray.sv
│           ├── adn_common_gray_to_bin.sv
│           └── adn_common_dual_port_bram.sv
├── testbench/
│   ├── adn_training_26_apb3_slave_tb.sv
│   └── adn_training_26_apb3_slave_tb/
│       ├── tc1.sv
│       ├── tc2.sv
│       ├── tc3.sv
│       ├── tc4.sv
│       ├── tc5.sv
│       ├── tc6.sv
│       └── tc7.sv
├── Makefile
└── readme.md
```

---

## 2. Parameter Specifications

| Parameter | Type | Default / Scope | Description |
| :--- | :---: | :---: | :--- |
| `ADDR_WIDTH` | `int` | Top Instantiation (`2`) | APB3 word address width (2-bit address selecting `0x0`–`0x3`). |
| `DATA_WIDTH` | `int` | Top Instantiation (`16`) | Width of APB3 registers, `pwdata`/`prdata`, and CDC FIFO data words. |
| `FIFO_SIZE` | `int` | Top Instantiation (`2`) | Log2 of each CDC FIFO depth (`DEPTH = 2^FIFO_SIZE = 4` entries). |
| `SYNC_STAGES` | `int` | Top Instantiation (`2`) | Number of flip-flop stages in each `adn_common_synchronizer` instance (flush and FIFO pointers). |

---

## 3. Top-Level Module Interface (`adn_training_26_apb3_slave_top`)

The top-level module exposes a dual-clock, dual-reset interface combining the 100 MHz AMBA APB3 slave signals with the 133 MHz loopback clock and reset. APB4-only signals (`pstrb`, `pprot`) are intentionally omitted.

| Port Name | Direction | Width | Domain | Description & Functionality |
| :--- | :---: | :---: | :---: | :--- |
| `pclk` | Input | `1` | 100 MHz | **APB3 Clock:** Reference clock for `adn_training_26_apb3_reg_if`, `u_fifo_out` write side, and `u_fifo_in` read side. |
| `presetn` | Input | `1` | 100 MHz | **APB3 Reset:** Active-low reset for the 100 MHz APB3 register domain and 100 MHz FIFO endpoints. |
| `clk_133` | Input | `1` | 133 MHz | **Loopback Clock:** Reference clock for the 133 MHz loopback logic, `u_sync_flush`, `u_fifo_out` read side, and `u_fifo_in` write side. |
| `rst_133_n` | Input | `1` | 133 MHz | **Loopback Reset:** Active-low reset for the 133 MHz loopback domain, `u_sync_flush`, and 133 MHz FIFO endpoints. |
| `paddr` | Input | `ADDR_WIDTH` | 100 MHz | **Address Bus:** 2-bit word address selecting `CTRL` (`0x0`), `STAT` (`0x1`), `DOUT` (`0x2`), or `DIN` (`0x3`). |
| `pwrite` | Input | `1` | 100 MHz | **Direction:** `1` selects a write transfer; `0` selects a read transfer. |
| `psel` | Input | `1` | 100 MHz | **Slave Select:** Asserted when this slave is targeted by the APB3 master. |
| `penable` | Input | `1` | 100 MHz | **Enable Strobe:** Asserted during the `ACCESS` phase of an APB3 transfer. |
| `pwdata` | Input | `DATA_WIDTH` | 100 MHz | **Write Data:** 16-bit write payload driven by the APB3 master. |
| `prdata` | Output | `DATA_WIDTH` | 100 MHz | **Read Data:** 16-bit read payload returned to the APB3 master (`0` for reserved bits and `WO` reads). |
| `pready` | Output | `1` | 100 MHz | **Ready / Wait State:** Driven `0` to stall a `DOUT` write when `u_fifo_out` is full or a `DIN` read when `u_fifo_in` is empty; `1` otherwise. |
| `pslverr` | Output | `1` | 100 MHz | **Slave Error:** Asserted (`1`) during the completing cycle of an illegal write to an `RO` register (`STAT`, `DIN`) or read from a `WO` register (`DOUT`); `0` otherwise. |

---

## 4. SystemVerilog Interface (`interface/adn_training_26_apb3_if.sv`)

| Phase | `psel` | `penable` | `pready` | Behavior |
| :--- | :---: | :---: | :---: | :--- |
| `IDLE` | `0` | `0` | `1` | No transfer active; bus signals quiescent. |
| `SETUP` | `1` | `0` | `1` | Master drives `paddr`, `pwrite`, and (for writes) `pwdata` for one `pclk` cycle. |
| `ACCESS` | `1` | `1` | `1` | Transfer completes on the rising `pclk` edge; slave updates `prdata` and `pslverr`. |
| `WAIT` | `1` | `1` | `0` | Slave extends the `ACCESS` phase (full `DOUT` write or empty `DIN` read) until `pready = 1`. |

---

## 5. Architecture & Submodule Decomposition

![APB3 Slave Architecture Block Diagram](apb3_slave_architecture.svg)

---

## 6. Register Map Summary

All registers are 16-bit (`15:0`), mapped on 2-bit word addresses (`ADDR_WIDTH = 2`), and reset to `0x0000`. Unused/reserved bits implement `WARL` behavior (always reading `0`).

| Register | Address | Reset Value | Type | Description |
| :--- | :--- | :--- | :--- | :--- |
| `CTRL` | `0x0` | `0x0000` | `RW` | Control register for APB3 slave FIFO operation (`[0] FLUSH`, `[15:1]` reserved `WARL`). |
| `STAT` | `0x1` | `0x0000` | `RO` | Status register for CDC FIFO entry counts (`[3:0] COUNT`, `[6:4] COUNT_OUT`, `[9:7] COUNT_IN`, `[15:10]` reserved `WARL`). |
| `DOUT` | `0x2` | `0x0000` | `WO` | Output data register for writing to `u_fifo_out` (`[15:0] DATA_OUT`). |
| `DIN` | `0x3` | `0x0000` | `RO` | Input data register for reading from `u_fifo_in` (`[15:0] DATA_IN`). |

For complete bitfield layouts, reset values, and access semantics, see [APB3_SLAVE_REGISTERS.md](APB3_SLAVE_REGISTERS.md).

---

## 7. CDC, Loopback & Flush Behavior

- **Gray-Code Sync:** Gray pointers cross via `adn_common_synchronizer` (configured by `SYNC_STAGES`, default `2`) inside `adn_common_cdc_fifo` (2–3 cycle latency, pessimistic full/empty).
- **Loopback:** Directly connects `u_fifo_out` read interface (`lb_data`, `lb_valid`, `lb_ready`) to `u_fifo_in` write interface on `clk_133` with no external ready/reset gating, preserving native `adn_common_cdc_fifo` reset behavior.
- **Counts (`STAT`):** `COUNT_OUT` (`6:4`, 0–4), `COUNT_IN` (`9:7`, 0–4), `COUNT` (`3:0`, `COUNT_IN + COUNT_OUT`, 0–8).
- **Flush (`CTRL[0]`):** Level-sensitive; `1` asserts `flush_100` (and synchronized `flush_133` via `u_sync_flush`), pulling `fifo_arst_100_n = presetn & ~flush_100` and `fifo_arst_133_n = rst_133_n & ~flush_133` low to flush both FIFOs; `0` resumes operation.

---

## 8. Design Notes

- Independent resets: `presetn` (100 MHz) and `rst_133_n` (133 MHz).
- Wait states: `pready = 0` on full `DOUT` write or empty `DIN` read.
- Errors: `pslverr = 1` on RO write (`STAT`, `DIN`) or WO read (`DOUT`).
- Reserved bits: `WARL` (writes accepted, reads return `0`).
- Synchronizer latency: 2–3 destination clock cycles.
- FWFT reads: Oldest unread word is available immediately when `data_out_valid_o` is high.
- Reuse: `adn_common_cdc_fifo` and `adn_common_synchronizer` (along with their internal helpers) come directly from `submodule/adn_common`.

---

## 9. Simulation & Build Guide

```bash
make simulate TOP=adn_training_26_apb3_slave_tb
make clean
```
