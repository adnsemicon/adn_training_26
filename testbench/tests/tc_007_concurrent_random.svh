// TC_007: Randomized mixed traffic (one APB master, so transfers are interleaved)
task automatic tc_concurrent_random();
  localparam int NUM_TRANSFERS = 1000;
  logic [DATA_WIDTH-1:0] value;
  apply_reset();

  for (int i = 0; i < NUM_TRANSFERS; i++) begin
    automatic int bias = ((i / 100) % 2) ? 70 : 30;  // fill phases and drain phases
    if ($urandom_range(0, 99) < bias) apb_xfer(1'b1, ADDR_DOUT, 16'($urandom), value);
    else apb_xfer(1'b0, ADDR_DIN, '0, value);
    // the scoreboard checks data and every PSLVERR
    repeat ($urandom_range(0, 3)) @(posedge pclk);
  end
endtask
