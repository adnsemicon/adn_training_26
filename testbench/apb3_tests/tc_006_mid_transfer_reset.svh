// TC_006: Reset with data stored and clean recovery
task automatic tc_mid_transfer_reset();
  logic [DATA_WIDTH-1:0] rd_data;
  apply_reset();
  for (int i = 0; i < 5; i++) write_word(16'h3000 + 16'(i));

  apply_reset();
  check_stat(0, 0);
  try_read();

  write_word(16'h55AA);
  read_word(rd_data);
  `NOTE_CASE(rd_data === 16'h55AA, 0,
             ("TC_006 recovery word: exp=0x55AA got=0x%04h", rd_data));
endtask
