// TC_011: Wrong access direction and reserved CTRL bits
task automatic tc_illegal_access();
  logic [DATA_WIDTH-1:0] value;
  apply_reset();

  apb_xfer(1'b1, ADDR_STAT, 16'hFFFF, value);
  `NOTE_CASE(last_err === 1'b1, 0, ("TC_011 write STAT refused: err=%0b", last_err));
  apb_xfer(1'b1, ADDR_DIN, 16'hFFFF, value);
  `NOTE_CASE(last_err === 1'b1, 0, ("TC_011 write DIN refused: err=%0b", last_err));
  apb_xfer(1'b0, ADDR_DOUT, '0, value);
  `NOTE_CASE(last_err === 1'b1, 0, ("TC_011 read DOUT refused: err=%0b", last_err));
  check_stat(0, 0);

  write_ctrl(16'hFFFE);
  apb_xfer(1'b0, ADDR_CTRL, '0, value);
  `NOTE_CASE(value === '0, 0,
             ("TC_011 CTRL reserved bits masked: exp=0x0000 got=0x%04h", value));
endtask
