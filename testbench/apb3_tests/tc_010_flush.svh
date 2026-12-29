// TC_010: CTRL.FLUSH
task automatic tc_flush();
  logic [DATA_WIDTH-1:0] value;
  apply_reset();
  for (int i = 0; i < 6; i++) write_word(16'h5000 + 16'(i));

  write_ctrl(16'h0001);
  apb_xfer(1'b0, ADDR_CTRL, '0, value);
  `NOTE_CASE(value === 16'h0001, 0,
             ("TC_010 CTRL.FLUSH set: exp=0x0001 got=0x%04h", value));
  try_write(16'hDEAD);
  try_read();
  check_stat(0, 0);

  write_ctrl(16'h0000);
  try_read();  // old data must be gone
  write_word(16'h5A5A);
  read_word(value);
  `NOTE_CASE(value === 16'h5A5A, 0,
             ("TC_010 post-flush word: exp=0x5A5A got=0x%04h", value));
endtask
