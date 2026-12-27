// TC6: Wait-State Stall (pready=0)
task automatic tc6();
    logic [DATA_WIDTH-1:0] rdata;
    logic err;
    int   stall_cycles;

    $display("--- TC6: Wait-State Stall (pready=0) ---");
    // Write 1 word and immediately read DIN before loopback completes.
    // The read stalls with pready=0 until the word arrives in CDC FIFO IN.
    apb_if.write(ADDR_DOUT, 16'hC601, err);
    `NOTE_CASE(!err, 1,
               ("tc6: write DOUT=0xC601 (err=%0b)", err));

    stall_cycles = 0;
    fork
        begin
            apb_if.read(ADDR_DIN, rdata, err);
        end
        begin
            @(posedge pclk iff (apb_if.psel && apb_if.penable && !apb_if.pwrite && (apb_if.paddr == ADDR_DIN)));
            while (!apb_if.pready && (stall_cycles < 50)) begin
                stall_cycles++;
                @(posedge pclk);
            end
        end
    join

    `NOTE_CASE(stall_cycles > 0, 1,
               ("tc6: DIN read stalled with pready=0 (%0d cycles)", stall_cycles));
    `NOTE_CASE(!err && (rdata == 16'hC601), 1,
               ("tc6: DIN completed cleanly after stall (exp=0xC601, got=0x%04h, err=%0b)", rdata, err));
endtask
