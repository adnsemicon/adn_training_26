// TC_003: Fill all 8 slots and drain
task automatic tc_burst_fill_drain();
  logic [DATA_WIDTH-1:0] rd_data;
  apply_reset();

  for (int i = 0; i < 3; i++) write_word(16'h1000 + 16'(i));
  settle();
  check_stat(3, 0);  // unequal counts
  for (int i = 3; i < CAPACITY; i++) write_word(16'h1000 + 16'(i));
  settle();
  check_stat(4, 4);

  for (int i = 0; i < CAPACITY; i++) read_word(rd_data);
  settle();
  check_stat(0, 0);
  `NOTE_CASE(expected_q.size() == 0, 0,
             ("TC_003 drained scoreboard empty: q_size=%0d", expected_q.size()));
endtask
