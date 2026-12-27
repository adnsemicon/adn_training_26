// TC2: WARL CTRL/STAT
task automatic tc2();
    logic [DATA_WIDTH-1:0] rdata;
    logic err;

    $display("--- TC2: WARL CTRL/STAT ---");
    apb_if.write(ADDR_CTRL, 16'hFFFE, err);
    `NOTE_CASE(!err, 1,
               ("tc2: write CTRL=0xFFFE accepted (err=%0b)", err));

    apb_if.read(ADDR_CTRL, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc2: CTRL reserved bits read 0 (got=0x%04h, err=%0b)", rdata, err));

    apb_if.write(ADDR_STAT, 16'hFFFF, err);
    `NOTE_CASE(err, 1,
               ("tc2: write STAT=0xFFFF flags pslverr (err=%0b)", err));

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc2: STAT unchanged after write (got=0x%04h, err=%0b)", rdata, err));
endtask
