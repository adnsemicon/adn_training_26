// Top: APB3 registers + two CDC FIFOs in loopback.
// loop_clk_i is the 133 MHz loopback clock.
module apb3_slave_top #(
    parameter int DW = 16,
    parameter int AW = 2,
    parameter int FIFO_ADDR_WIDTH = 2
)(
    input  logic          PCLK,        // 100 MHz
    input  logic          PRESETn,
    input  logic          loop_clk_i,  // 133 MHz
    input  logic [AW-1:0] PADDR,
    input  logic          PSEL,
    input  logic          PENABLE,
    input  logic          PWRITE,
    input  logic [DW-1:0] PWDATA,
    output logic [DW-1:0] PRDATA,
    output logic          PREADY,
    output logic          PSLVERR
);

    localparam int FIFO_COUNT_WIDTH = FIFO_ADDR_WIDTH + 1;

    // ------------------------------------------------------------------
    // Resets
    // ------------------------------------------------------------------
    logic fifo_flush;

    // Loop domain: assert at once, release on a loop_clk_i edge
    (* ASYNC_REG = "TRUE" *) logic [1:0] loop_rst_sync;
    logic loop_rst_n;

    always_ff @(posedge loop_clk_i or negedge PRESETn) begin
        if (!PRESETn) loop_rst_sync <= 2'b00;
        else              loop_rst_sync <= {loop_rst_sync[0], 1'b1};
    end

    assign loop_rst_n = loop_rst_sync[1];

    // The FIFO has no flush port, so flush is done through its reset.
    // Registered so that the asynchronous reset is glitch free.
    logic fifo_rst_n;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) fifo_rst_n <= 1'b0;
        else          fifo_rst_n <= !fifo_flush;
    end

    // APB side may use the FIFOs only after the loop side is out of reset
    (* ASYNC_REG = "TRUE" *) logic [1:0] up_sync;
    logic fifo_up;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) up_sync <= 2'b00;
        else              up_sync <= {up_sync[0], loop_rst_n};
    end

    assign fifo_up = up_sync[1];

    // ------------------------------------------------------------------
    // FIFO signals
    // ------------------------------------------------------------------
    logic [DW-1:0] out_fifo_wdata, out_fifo_rdata;
    logic out_fifo_wvalid, out_fifo_wready, out_fifo_rvalid, out_fifo_rready;
    logic [FIFO_COUNT_WIDTH-1:0] out_fifo_count;

    logic [DW-1:0] in_fifo_wdata, in_fifo_rdata;
    logic in_fifo_wvalid, in_fifo_wready, in_fifo_rvalid, in_fifo_rready;
    logic [FIFO_COUNT_WIDTH-1:0] in_fifo_count;

    apb3_slave_regs #(.DW(DW), .AW(AW), .COUNT_WIDTH(FIFO_COUNT_WIDTH)) u_apb3_slave_regs (
        .PCLK(PCLK), .PRESETn(PRESETn),
        .PADDR(PADDR), .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PWDATA(PWDATA), .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR),
        .fifo_out_data(out_fifo_wdata), .fifo_out_valid(out_fifo_wvalid),
        .fifo_out_ready(out_fifo_wready && fifo_up), .count_out(out_fifo_count),
        .fifo_in_data(in_fifo_rdata), .fifo_in_valid(in_fifo_rvalid && fifo_up),
        .fifo_in_ready(in_fifo_rready), .count_in(in_fifo_count),
        .fifo_flush(fifo_flush)
    );

    /* verilator lint_off PINCONNECTEMPTY */
    // Output FIFO: PCLK -> loop_clk_i
    adn_common_cdc_fifo #(
        .DATA_WIDTH(DW), .FIFO_SIZE(FIFO_ADDR_WIDTH), .SYNC_STAGES(2)
    ) u_output_fifo (
        .data_in_i        (out_fifo_wdata),
        .data_in_valid_i  (out_fifo_wvalid && fifo_up),
        .data_in_ready_o  (out_fifo_wready),
        .data_in_arst_ni  (fifo_rst_n),
        .data_in_clk_i    (PCLK),
        .data_in_count_o  (out_fifo_count),
        .data_out_o       (out_fifo_rdata),
        .data_out_valid_o (out_fifo_rvalid),
        .data_out_ready_i (out_fifo_rready),
        .data_out_arst_ni (loop_rst_n),
        .data_out_clk_i   (loop_clk_i),
        .data_out_count_o ()
    );

    // Input FIFO: loop_clk_i -> PCLK
    adn_common_cdc_fifo #(
        .DATA_WIDTH(DW), .FIFO_SIZE(FIFO_ADDR_WIDTH), .SYNC_STAGES(2)
    ) u_input_fifo (
        .data_in_i        (in_fifo_wdata),
        .data_in_valid_i  (in_fifo_wvalid),
        .data_in_ready_o  (in_fifo_wready),
        .data_in_arst_ni  (loop_rst_n),
        .data_in_clk_i    (loop_clk_i),
        .data_in_count_o  (),
        .data_out_o       (in_fifo_rdata),
        .data_out_valid_o (in_fifo_rvalid),
        .data_out_ready_i (in_fifo_rready),
        .data_out_arst_ni (fifo_rst_n),
        .data_out_clk_i   (PCLK),
        .data_out_count_o (in_fifo_count)
    );
    /* verilator lint_on PINCONNECTEMPTY */

    // Loopback
    assign in_fifo_wdata   = out_fifo_rdata;
    assign in_fifo_wvalid  = out_fifo_rvalid;
    assign out_fifo_rready = in_fifo_wready;

endmodule