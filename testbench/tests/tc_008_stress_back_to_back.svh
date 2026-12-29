// TC_008: Back-to-back APB transfers
task automatic tc_stress_back_to_back();
  logic [DATA_WIDTH-1:0] rd_data;
  apply_reset();
  @(negedge pclk);
  back_to_back = 1'b1;
  for (int burst = 0; burst < 30; burst++) begin
    for (int i = 0; i < 5; i++) write_word(16'((burst << 8) | i));
    for (int i = 0; i < 5; i++) read_word(rd_data);
  end
  back_to_back = 1'b0;
  `NOTE_CASE(expected_q.size() == 0, 0,
             ("TC_008 back-to-back drained: q_size=%0d", expected_q.size()));
endtask
