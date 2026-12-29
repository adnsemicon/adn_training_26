// TC_001: Reset assertion and de-assertion verification
task automatic tc_reset();
  logic [DATA_WIDTH-1:0] value;
  apply_reset();
  apb_xfer(1'b0, ADDR_CTRL, '0, value);
  `NOTE_CASE(value === '0, 0, ("TC_001 CTRL after reset: exp=0x0000 got=0x%04h", value));
  `NOTE_CASE(last_waits == 0, 0, ("TC_001 CTRL read wait cycles: exp=0 got=%0d", last_waits));
  check_stat(0, 0);
endtask
