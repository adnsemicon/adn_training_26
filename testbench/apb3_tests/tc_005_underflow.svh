// TC_005: Underflow protection
task automatic tc_underflow();
  apply_reset();
  try_read();
  `NOTE_CASE(last_waits == STUCK_CYCLES, 0,
             ("TC_005 underflow stuck_cycles: exp=%0d got=%0d", STUCK_CYCLES, last_waits));
  check_stat(0, 0);
endtask
