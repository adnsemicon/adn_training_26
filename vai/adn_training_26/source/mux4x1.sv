module mux4x1;
(
    input   logic [3:0]   a_i,
    input   logic [1:0]   sel_i,
    input   logic         arst_ni,
    output  logic         y_o
);
always_comb begin
    if (!arst_ni) y_o = 'b0;
    else y_o = a_i[sel_i];
end

endmodule