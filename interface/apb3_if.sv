interface apb3_if (input logic pclk, input logic presetn);
  logic        psel, penable, pwrite, pready, pslverr;
  logic [1:0]  paddr;
  logic [15:0] pwdata, prdata;

  modport master(output psel, penable, pwrite, paddr, pwdata,
                 input  prdata, pready, pslverr, pclk, presetn);
  modport slave (input  psel, penable, pwrite, paddr, pwdata, pclk, presetn,
                 output prdata, pready, pslverr);

  // APB protocol assertions
  a_setup_access: assert property (@(posedge pclk) disable iff (!presetn)
    (psel && !penable) |=> (psel && penable))
    else $error("access phase did not follow setup");
  a_stable: assert property (@(posedge pclk) disable iff (!presetn)
    (psel && !penable) |=> ($stable(paddr) && $stable(pwrite) && $stable(pwdata)))
    else $error("address/control/data changed");
  a_enable: assert property (@(posedge pclk) disable iff (!presetn)
    penable |-> psel)
    else $error("penable without psel");
endinterface