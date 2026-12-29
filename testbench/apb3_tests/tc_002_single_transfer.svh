// TC_002: Single word loopback
task automatic tc_single_transfer();
  automatic logic [DATA_WIDTH-1:0] patterns[4] = '{16'h0000, 16'h5555, 16'hAAAA, 16'hFFFF};
  logic [DATA_WIDTH-1:0] rd_data;
  apply_reset();

  for (int p = 0; p < 4; p++) begin
    write_word(patterns[p]);
    read_word(rd_data);
    `NOTE_CASE(rd_data === patterns[p], 0,
               ("TC_002 loopback[%0d]: exp=0x%04h got=0x%04h", p, patterns[p], rd_data));
    `NOTE_CASE(last_waits > 0, 0,
               ("TC_002 CDC wait[%0d]: waits=%0d (exp > 0)", p, last_waits));
    settle();
    check_stat(0, 0);
  end
endtask
