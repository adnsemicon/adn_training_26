`ifndef APB3_REGS_SVH
`define APB3_REGS_SVH
`define REG_CTRL 2'd0  // RW: [0] flush
`define REG_STAT 2'd1  // RO: [9:7] count_in, [6:4] count_out, [3:0] count
`define REG_DOUT 2'd2  // WO: push to TX FIFO
`define REG_DIN  2'd3  // RO: pop from RX FIFO
`endif