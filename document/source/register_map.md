# APB3 Register Map

All registers are 16-bit. `PADDR[1:0]` is treated as a word address.

| Register | Address | Access | Description |
|---|---:|---|---|
| CTRL | 0x0 | RW | Bit 0 FLUSH; bits 15:1 reserved, read zero |
| STAT | 0x1 | RO | COUNT[3:0], COUNT_OUT[6:4], COUNT_IN[9:7] |
| DOUT | 0x2 | WO | Write one word into output FIFO |
| DIN | 0x3 | RO | Read and pop one word from input FIFO |

`COUNT = COUNT_OUT + COUNT_IN`. Each FIFO is depth 4. `FLUSH` is level-sensitive:
write 1 to assert and 0 to release. APB waits while DOUT FIFO is full or DIN
FIFO is empty. A transfer completes on PCLK rising edge when
`PSEL && PENABLE && PREADY` is true.

**Address assumption:** this RTL uses word addresses 0,1,2,3. Confirm whether
your interconnect expects byte offsets 0,2,4,6 instead.
