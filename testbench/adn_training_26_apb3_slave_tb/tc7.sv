// TC7: Level-Sensitive FLUSH (CTRL[0])
task automatic tc7();
    logic [DATA_WIDTH-1:0] rdata;
    logic err;

    $display("--- TC7: Level-Sensitive FLUSH ---");
    apb_if.write(ADDR_DOUT, 16'hD001, err);
    apb_if.write(ADDR_DOUT, 16'hD002, err);
    wait_pclk(10);

    // Assert FLUSH
    apb_if.write(ADDR_CTRL, 16'h0001, err);
    `NOTE_CASE(!err, 1,
               ("tc7: write CTRL=0x0001 (err=%0b)", err));

    apb_if.read(ADDR_CTRL, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0001), 1,
               ("tc7: CTRL reads 0x0001 (got=0x%04h, err=%0b)", rdata, err));

    wait_pclk(10);
    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc7: STAT cleared by FLUSH (got=0x%04h, err=%0b)", rdata, err));

    // Deassert FLUSH and verify fresh loopback
    apb_if.write(ADDR_CTRL, 16'h0000, err);
    apb_if.read(ADDR_CTRL, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc7: CTRL cleared to 0x0000 (got=0x%04h, err=%0b)", rdata, err));

    wait_pclk(5);
    apb_if.write(ADDR_DOUT, 16'hE007, err);
    wait_pclk(25);

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0081), 1,
               ("tc7: STAT after fresh loopback (exp=0x0081, got=0x%04h, err=%0b)", rdata, err));

    apb_if.read(ADDR_DIN, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'hE007), 1,
               ("tc7: DIN after flush recovery (exp=0xE007, got=0x%04h, err=%0b)", rdata, err));

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc7: STAT empty after final read (got=0x%04h, err=%0b)", rdata, err));
endtask
