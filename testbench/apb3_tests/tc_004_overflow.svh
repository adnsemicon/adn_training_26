// TC_004: Overflow protection
task automatic tc_overflow();
  logic [DATA_WIDTH-1:0] rd_data;
  apply_reset();

  for (int i = 0; i < CAPACITY; i++) write_word(16'h2000 + 16'(i));
  settle();
  try_write(16'hDEAD);
  `NOTE_CASE(last_waits == STUCK_CYCLES, 0,
             ("TC_004 overflow stuck_cycles: exp=%0d got=%0d", STUCK_CYCLES, last_waits));
  check_stat(4, 4);

  for (int i = 0; i < CAPACITY; i++) begin
    read_word(rd_data);
    `NOTE_CASE(rd_data === 16'h2000 + 16'(i), 1,
               ("TC_004 drain[%0d]: exp=0x%04h got=0x%04h", i, 16'h2000 + 16'(i), rd_data));
  end
endtask
