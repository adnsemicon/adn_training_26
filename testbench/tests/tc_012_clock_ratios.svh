// TC_012: Several clock ratios
task automatic tc_clock_ratios();
  automatic realtime p_half[4] = '{3.5ns, 5ns, 3ns, 31ns};
  automatic realtime l_half[4] = '{5ns, 3.5ns, 31ns, 3ns};
  logic [DATA_WIDTH-1:0] rd_data;

  for (int r = 0; r < 4; r++) begin
    stop_clocks();
    pclk_half = p_half[r];
    loop_half = l_half[r];
    apply_reset();
    try_read();
    for (int i = 0; i < CAPACITY; i++) write_word(16'h6000 + 16'(i));
    settle();
    check_stat(4, 4);
    try_write(16'hDEAD);
    for (int i = 0; i < CAPACITY; i++) read_word(rd_data);
    for (int i = 0; i < 20; i++) begin
      write_word(16'h6100 + 16'(i));
      read_word(rd_data);
    end
  end

  stop_clocks();
  pclk_half = 5ns;
  loop_half = 3.5ns;
endtask
