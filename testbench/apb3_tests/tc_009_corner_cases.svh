// TC_009: Boundary conditions
task automatic tc_corner_cases();
  logic [DATA_WIDTH-1:0] rd_data;
  apply_reset();
  for (int i = 0; i < CAPACITY; i++) write_word(16'h4000 + 16'(i));
  settle();

  // Free one slot and write at once: may wait, must not fail
  for (int i = 0; i < 20; i++) begin
    read_word(rd_data);
    write_word(16'h4100 + 16'(i));
  end
  for (int i = 0; i < CAPACITY; i++) read_word(rd_data);
  `NOTE_CASE(rd_data === 16'h4113, 0,
             ("TC_009 final drained word: exp=0x4113 got=0x%04h", rd_data));
  try_read();
endtask
