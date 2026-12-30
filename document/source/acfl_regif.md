# acfl_regif (module)

### Author: Foez Ahmed (foez.official@gmail.com)

### Source: acfl_regif.sv

## Top IO

<img src="./acfl_regif_top.svg">

<img src="./acfl_regif_des.svg">

## Parameters

_None_


## Ports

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
|flush_o|output|logic||Output flag to flush the ACFL state or FIFO|
|do_o|output|logic [15:0]||Data output bus, typically passed through from write data|
|dov_o|output|logic||Data output valid flag indicating do_o is valid|
|dor_i|input|logic||Data output ready input, handshaking signal|
|co_i|input|logic [ 2:0]||Count input value used for counter configuration|
|di_i|input|logic [15:0]||Data input bus carrying external data value|
|div_i|input|logic||Divider control input, when high enables division|
|dir_o|output|logic||Divider reset output flag|
|ci_i|input|logic [ 2:0]||Count input value for counter logic|


## Description

The `acfl_regif` module is a register interface for the ACFL (Adaptive Clock Frequency Lock) block. It provides a standardized interface for reading and writing configuration and status registers, facilitating control and monitoring of the clock generation and locking mechanisms within the design. This module acts as the bridge between the system bus and the ACFL functional blocks, ensuring proper synchronization and data transfer.

The `acfl_regif` module is used to provide a register-level interface for the ACFL (Adaptive Clock Frequency Lock) hardware block. Its primary use case is to allow system software or a debug master to configure the ACFL parameters (such as reset control and count values) and to read back status and current configuration data. It supports operations like resetting the ACFL state, initiating clock frequency adjustments, and reporting error conditions or current count values, enabling runtime control and verification of the clock locking process.

| REVISION | DATE       | AUTHOR          | DESCRIPTION                                            |
|----------|------------|-----------------|--------------------------------------------------------|
| 0.1      | 2026-12-30 | Foez Ahmed | Initial version                                        |
| 1.0      | 2026-12-30 | Foez Ahmed | Stable release                                         |

Author : Foez Ahmed (foez.official@gmail.com)
