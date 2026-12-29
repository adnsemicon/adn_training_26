module adn_common_cdc_fifo #(
    parameter int DATA_WIDTH=16,
    parameter int FIFO_SIZE=2,       // log2(depth), 2 => depth 4
    parameter int SYNC_STAGES=2
)(
    input logic [DATA_WIDTH-1:0] data_in_i,
    input logic data_in_valid_i,
    output logic data_in_ready_o,
    input logic data_in_arst_ni,
    input logic data_in_clk_i,
    output logic [FIFO_SIZE:0] data_in_count_o,

    output logic [DATA_WIDTH-1:0] data_out_o,
    output logic data_out_valid_o,
    input logic data_out_ready_i,
    input logic data_out_arst_ni,
    input logic data_out_clk_i,
    output logic [FIFO_SIZE:0] data_out_count_o
);
    localparam int DEPTH=1 << FIFO_SIZE;
    localparam int PTR_W=FIFO_SIZE+1;

    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    logic [PTR_W-1:0] wr_bin, wr_gray, rd_bin, rd_gray;
    logic [PTR_W-1:0] wr_bin_next, wr_gray_next, rd_bin_next, rd_gray_next;
    logic wr_full, rd_empty, wr_full_next, rd_empty_next;
    logic wr_fire, rd_fire;
    (* ASYNC_REG="TRUE" *) logic [PTR_W-1:0] rd_gray_sync [0:SYNC_STAGES-1];
    (* ASYNC_REG="TRUE" *) logic [PTR_W-1:0] wr_gray_sync [0:SYNC_STAGES-1];
    logic [PTR_W-1:0] rd_bin_sync, wr_bin_sync;

    function automatic logic [PTR_W-1:0] bin_to_gray(input logic [PTR_W-1:0] b);
        return (b >> 1) ^ b;
    endfunction

    function automatic logic [PTR_W-1:0] gray_to_bin(input logic [PTR_W-1:0] g);
        logic [PTR_W-1:0] b;
        b[PTR_W-1]=g[PTR_W-1];
        for (int i=PTR_W-2; i>=0; i--) b[i]=b[i+1]^g[i];
        return b;
    endfunction

    assign data_in_ready_o  = !wr_full;
    assign data_out_valid_o = !rd_empty;
    assign wr_fire = data_in_valid_i && data_in_ready_o;
    assign rd_fire = data_out_valid_o && data_out_ready_i;

    always_comb begin
        wr_bin_next  = wr_bin + wr_fire;
        wr_gray_next = bin_to_gray(wr_bin_next);
        rd_bin_next  = rd_bin + rd_fire;
        rd_gray_next = bin_to_gray(rd_bin_next);
        wr_full_next = (wr_gray_next ==
            {~rd_gray_sync[SYNC_STAGES-1][PTR_W-1:PTR_W-2],
               rd_gray_sync[SYNC_STAGES-1][PTR_W-3:0]});
        rd_empty_next = (rd_gray_next == wr_gray_sync[SYNC_STAGES-1]);
        rd_bin_sync = gray_to_bin(rd_gray_sync[SYNC_STAGES-1]);
        wr_bin_sync = gray_to_bin(wr_gray_sync[SYNC_STAGES-1]);
    end

    always_ff @(posedge data_in_clk_i or negedge data_in_arst_ni) begin
        if (!data_in_arst_ni) begin
            wr_bin<='0; wr_gray<='0; wr_full<=1'b0;
        end else begin
            wr_bin<=wr_bin_next; wr_gray<=wr_gray_next; wr_full<=wr_full_next;
        end
    end

    always_ff @(posedge data_out_clk_i or negedge data_out_arst_ni) begin
        if (!data_out_arst_ni) begin
            rd_bin<='0; rd_gray<='0; rd_empty<=1'b1;
        end else begin
            rd_bin<=rd_bin_next; rd_gray<=rd_gray_next; rd_empty<=rd_empty_next;
        end
    end

    always_ff @(posedge data_in_clk_i or negedge data_in_arst_ni) begin
        if (!data_in_arst_ni) begin
            for (int i=0;i<SYNC_STAGES;i++) rd_gray_sync[i]<='0;
        end else begin
            rd_gray_sync[0]<=rd_gray;
            for (int i=1;i<SYNC_STAGES;i++) rd_gray_sync[i]<=rd_gray_sync[i-1];
        end
    end

    always_ff @(posedge data_out_clk_i or negedge data_out_arst_ni) begin
        if (!data_out_arst_ni) begin
            for (int i=0;i<SYNC_STAGES;i++) wr_gray_sync[i]<='0;
        end else begin
            wr_gray_sync[0]<=wr_gray;
            for (int i=1;i<SYNC_STAGES;i++) wr_gray_sync[i]<=wr_gray_sync[i-1];
        end
    end

    always_ff @(posedge data_in_clk_i)
        if (wr_fire) mem[wr_bin[FIFO_SIZE-1:0]]<=data_in_i;

    // First-word-fall-through output.
    assign data_out_o=mem[rd_bin[FIFO_SIZE-1:0]];

    assign data_in_count_o=wr_bin-rd_bin_sync;
    assign data_out_count_o=wr_bin_sync-rd_bin;

`ifndef SYNTHESIS
    initial begin
        if (FIFO_SIZE<2) $fatal(1,"FIFO_SIZE must be >= 2");
        if (SYNC_STAGES<2) $fatal(1,"SYNC_STAGES must be >= 2");
    end
`endif
endmodule
