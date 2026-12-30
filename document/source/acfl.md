# acfl (module)

### Author: Foez Ahmed (foez.official@gmail.com)

### Source: acfl.sv

## Top IO

<img src="./acfl_top.svg">

## Parameters

_None_


## Ports

|Name|Direction|Type|Dimension|Description|
|-|-|-|-|-|
|arst2_ni|input|logic||Asynchronous reset for clock domain 2, active low|
|clk2_i|input|logic||Clock signal for clock domain 2|
|arst_ni|input|logic||Asynchronous reset, active low|
|clk_i|input|logic||Main clock signal|
|psel_i|input|logic||Select signal|
|penable_i|input|logic||Enable signal|
|paddr_i|input|logic [ 1:0]||Address bus (2-bit)|
|pwrite_i|input|logic||Write enable signal|
|pwdata_i|input|logic [15:0]||Write data bus (16-bit)|
|pready_o|output|logic||Ready output signal|
|prdata_o|output|logic [15:0]||Read data bus (16-bit)|
|pslverr_o|output|logic||Slave error output signal|


## Description

| REVISION | DATE       | AUTHOR          | DESCRIPTION                                            |
|----------|------------|-----------------|--------------------------------------------------------|
| 0.1      | 2026-12-30 | Foez Ahmed | Initial version                                        |
| 1.0      | 2026-12-30 | Foez Ahmed | Stable release                                         |

Author : Foez Ahmed (foez.official@gmail.com)
