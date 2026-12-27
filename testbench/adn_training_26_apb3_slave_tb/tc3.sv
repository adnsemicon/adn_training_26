// TC3: RO/WO Access Violations (pslverr)
task automatic tc3();
    logic [DATA_WIDTH-1:0] rdata;
    logic err;

    $display("--- TC3: RO/WO Access Violations ---");
    apb_if.write(ADDR_STAT, 16'h1234, err);
    `NOTE_CASE(err, 1,
               ("tc3: write STAT returns pslverr (err=%0b)", err));

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc3: STAT unchanged (got=0x%04h, err=%0b)", rdata, err));

    apb_if.write(ADDR_DIN, 16'h5678, err);
    `NOTE_CASE(err, 1,
               ("tc3: write DIN returns pslverr (err=%0b)", err));

    apb_if.read(ADDR_DOUT, rdata, err);
    `NOTE_CASE(err && (rdata == 16'h0000), 1,
               ("tc3: read DOUT returns pslverr and 0 (got=0x%04h, err=%0b)", rdata, err));
endtask
