// TC4: Single-Word Loopback
task automatic tc4();
    logic [DATA_WIDTH-1:0] rdata;
    logic err;

    $display("--- TC4: Single-Word Loopback ---");
    apb_if.write(ADDR_DOUT, 16'h55AA, err);
    `NOTE_CASE(!err, 1,
               ("tc4: write DOUT=0x55AA (err=%0b)", err));

    wait_pclk(25);

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0081), 1,
               ("tc4: STAT after loopback (exp=0x0081, got=0x%04h, err=%0b)", rdata, err));

    apb_if.read(ADDR_DIN, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h55AA), 1,
               ("tc4: DIN match (exp=0x55AA, got=0x%04h, err=%0b)", rdata, err));

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc4: STAT empty after read (got=0x%04h, err=%0b)", rdata, err));
endtask
