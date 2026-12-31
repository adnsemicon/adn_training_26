# acfl_regif (module)

### Author: Foez Ahmed (foez.official@gmail.com)

### Source: acfl_regif.sv

## Top IO

<img src="./acfl_regif_top.svg">

## Parameters

_None_


## Ports

<img src="./acfl_regif_des.svg">

|Name|Direction|Type|Dimension|Description|
|-|-|-|-|-|
|arst_ni|input|logic||Active low asynchronous reset input|
|clk_i|input|logic||Clock input signal|
|req_i|input|logic||Request signal indicating a valid bus transaction|
|addr_i|input|logic [ 1:0]||Address bus to select register offset|
|we_i|input|logic||Write enable signal, high to write to register|
|wdata_i|input|logic [15:0]||Write data bus carrying the value to be stored|
|rdata_o|output|logic [15:0]||Read data bus returning the register contents|
|err_o|output|logic||Error flag output, asserted on illegal access or fault|
|do_o|output|logic [15:0]||Data output bus, typically passed through from write data|
|dov_o|output|logic||Data output valid flag indicating do_o is valid|
|dor_i|input|logic||Data output ready input, handshaking signal|
|co_i|input|logic [ 2:0]||Count input value used for counter configuration|
|flush_o|output|logic||Output flag to flush the ACFL state or FIFO|
|di_i|input|logic [15:0]||Data input bus carrying external data value|
|div_i|input|logic||Divider control input, when high enables division|
|dir_o|output|logic||Divider reset output flag|
|ci_i|input|logic [ 2:0]||Count input value for counter logic|


## Description

The `acfl_regif` module is a register interface for the ACFL (APB CDC FIFO Loopback) block. It
provides a standardized interface for reading and writing configuration and status registers,
facilitating control and monitoring status mechanisms within the design. This module acts as the
bridge between the system bus and the ACFL functional blocks, ensuring proper synchronization and
data transfer.

| REVISION | DATE       | AUTHOR          | DESCRIPTION                                            |
|----------|------------|-----------------|--------------------------------------------------------|
| 0.1      | 2026-12-30 | Foez Ahmed      | Initial version                                        |
| 1.0      | 2026-12-30 | Foez Ahmed      | Stable release                                         |

Author : Foez Ahmed (foez.official@gmail.com)
