# adn_apb3_cdc_fifo_loopback (module)

### Author: Asadul Akther (rafiasadul27@gmail.com)

### Source: adn_apb3_cdc_fifo_loopback.sv

## Top IO

<img src="./adn_apb3_cdc_fifo_loopback_top.svg">

## Parameters

|Name|Type|Dimension|Default|Description|
|-|-|-|-|-|
|DATA_WIDTH|int||16||
|FIFO_SIZE|int||2|depth 4|
|SYNC_STAGES|int||2||


## Ports

|Name|Direction|Type|Dimension|Description|
|-|-|-|-|-|
|pclk_i|input|logic|||
|preset_ni|input|logic|||
|psel_i|input|logic|||
|penable_i|input|logic|||
|pwrite_i|input|logic|||
|paddr_i|input|logic [1:0]||word address: 0 CTRL, 1 STAT, 2 DOUT, 3 DIN|
|pwdata_i|input|logic [15:0]|||
|prdata_o|output|logic [15:0]|||
|pready_o|output|logic|||
|pslverr_o|output|logic|||
|loop_clk_i|input|logic|||


## Description

### Purpose
This module implements an APB3-controlled asynchronous FIFO loopback system,
designed to transfer 16-bit data safely between two independent clock domains
(100 MHz and 133 MHz). It integrates two Clock Domain Crossing (CDC) FIFOs
using Gray-coded pointers and multi-stage synchronizers to ensure reliable
data transfer and minimize metastability risks.

### Use Case
The `adn_apb3_cdc_fifo_loopback` module provides an APB3 slave interface for
writing and reading data through an asynchronous FIFO loopback path. Data
written through the APB3 interface is stored in the output CDC FIFO, transferred
to the 133 MHz clock domain, looped back internally, and stored in the input
CDC FIFO before being read back through APB3. The design supports FIFO status
monitoring, programmable control, backpressure handling, and FIFO flushing.

| REVISION | DATE       | AUTHOR          | DESCRIPTION                  |
|----------|------------|-----------------|------------------------------|
| 0.1      | 2026-12-29 | Asadul Akther   | Initial version              |

Author : Asadul Akther (rafiasadul27@gmail.com)
