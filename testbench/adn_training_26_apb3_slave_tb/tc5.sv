// TC5: 4-Word Burst Loopback
task automatic tc5();
    logic [DATA_WIDTH-1:0] words [4] = '{16'hA001, 16'hA002, 16'hA003, 16'hA004};
    logic [DATA_WIDTH-1:0] rdata;
    logic err;

    $display("--- TC5: 4-Word Burst Loopback ---");
    for (int i = 0; i < 4; i++) begin
        apb_if.write(ADDR_DOUT, words[i], err);
        `NOTE_CASE(!err, 1,
                   ("tc5: write DOUT[%0d]=0x%04h (err=%0b)", i, words[i], err));
    end

    wait_pclk(25);

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0204), 1,
               ("tc5: STAT after burst (exp=0x0204, got=0x%04h, err=%0b)", rdata, err));

    for (int i = 0; i < 4; i++) begin
        apb_if.read(ADDR_DIN, rdata, err);
        `NOTE_CASE(!err && (rdata == words[i]), 1,
                   ("tc5: DIN[%0d] (exp=0x%04h, got=0x%04h, err=%0b)", i, words[i], rdata, err));
    end

    apb_if.read(ADDR_STAT, rdata, err);
    `NOTE_CASE(!err && (rdata == 16'h0000), 1,
               ("tc5: STAT empty after burst read (got=0x%04h, err=%0b)", rdata, err));
endtask
