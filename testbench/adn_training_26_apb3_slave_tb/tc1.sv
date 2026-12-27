// TC1: Reset Defaults
task automatic tc1();
    logic [DATA_WIDTH-1:0] rdata;
    logic err;

    $display("--- TC1: Reset Defaults ---");
    apb_if.read(ADDR_CTRL, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc1: CTRL after reset (got=0x%04h, err=%0b)", rdata, err));

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc1: STAT after reset (got=0x%04h, err=%0b)", rdata, err));
endtask
