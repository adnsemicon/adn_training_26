# adn_common_cdc_fifo (module)

### Author: Asadul Akther (rafiasadul27@gmail.com)

### Source: cdc_fifo.sv

## Top IO

<img src="./adn_common_cdc_fifo_top.svg">

## Parameters

|Name|Type|Dimension|Default|Description|
|-|-|-|-|-|
|DATA_WIDTH|int||8||
|FIFO_SIZE|int||4||
|SYNC_STAGES|int||2||


## Ports

|Name|Direction|Type|Dimension|Description|
|-|-|-|-|-|
|data_in_i|input|logic [DATA_WIDTH-1:0]||Input interface (Write Domain)|
|data_in_valid_i|input|logic|||
|data_in_ready_o|output|logic|||
|data_in_arst_ni|input|logic|||
|data_in_clk_i|input|logic|||
|data_in_count_o|output|logic [FIFO_SIZE:0]|||
|data_out_o|output|logic [DATA_WIDTH-1:0]||Output interface (Read Domain)|
|data_out_valid_o|output|logic|||
|data_out_ready_i|input|logic|||
|data_out_arst_ni|input|logic|||
|data_out_clk_i|input|logic|||
|data_out_count_o|output|logic [FIFO_SIZE:0]|||


## Description

Author : Asadul Akther (rafiasadul27@gmail.com)
