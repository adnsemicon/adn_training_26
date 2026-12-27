// APB3 register bank: CTRL, STAT, DOUT, DIN
module apb3_slave_regs #(
    parameter int DW          = 16,
    parameter int AW          = 2,
    parameter int COUNT_WIDTH = AW + 1,
    parameter int FLUSH_MIN   = 8,  // minimum flush length in PCLK cycles
    parameter int TIMEOUT     = 32  // max wait states before PSLVERR
)(
    input  logic                   PCLK,
    input  logic                   PRESETn,
    // APB3
    input  logic [AW-1:0]          PADDR,
    input  logic                   PSEL,
    input  logic                   PENABLE,
    input  logic                   PWRITE,
    input  logic [DW-1:0]          PWDATA,
    output logic [DW-1:0]          PRDATA,
    output logic                   PREADY,
    output logic                   PSLVERR,
    // Output FIFO (APB write side)
    output logic [DW-1:0]          fifo_out_data,
    output logic                   fifo_out_valid,
    input  logic                   fifo_out_ready,
    input  logic [COUNT_WIDTH-1:0] count_out,
    // Input FIFO (APB read side)
    input  logic [DW-1:0]          fifo_in_data,
    input  logic                   fifo_in_valid,
    output logic                   fifo_in_ready,
    input  logic [COUNT_WIDTH-1:0] count_in,
    // FIFO control
    output logic                   fifo_flush
);

    localparam logic [AW-1:0] ADDR_CTRL = 'h0;
    localparam logic [AW-1:0] ADDR_STAT = 'h1;
    localparam logic [AW-1:0] ADDR_DOUT = 'h2;
    localparam logic [AW-1:0] ADDR_DIN  = 'h3;

    logic [DW-1:0]        ctrl_reg;
    logic                 access;
    logic                 apb_transfer_done;
    logic [COUNT_WIDTH:0] total_count;
    logic [$clog2(FLUSH_MIN+1)-1:0] flush_cnt;

    logic [$clog2(TIMEOUT+1)-1:0] wait_cnt;
    logic                         timed_out;

    assign timed_out         = (int'(wait_cnt) == TIMEOUT);
    assign access            = PSEL && PENABLE;
    assign apb_transfer_done = access && PREADY;
    assign fifo_flush        = ctrl_reg[0];
    assign total_count       = {1'b0, count_out} + {1'b0, count_in};

    always_comb begin
        PRDATA         = '0;
        PREADY         = 1'b1;
        PSLVERR        = 1'b0;
        fifo_out_data  = PWDATA;
        fifo_out_valid = 1'b0;
        fifo_in_ready  = 1'b0;

        if (access) begin
            if (PWRITE) begin
                case (PADDR)
                    // Stall the flush-release write until both clock domains have flushed
                    ADDR_CTRL: PREADY = !(fifo_flush && !PWDATA[0] && int'(flush_cnt) < FLUSH_MIN);
                    ADDR_STAT: PSLVERR = 1'b1;
                    ADDR_DOUT: begin
                        if (fifo_flush)
                            PSLVERR = 1'b1;
                        else begin
                            PREADY         = fifo_out_ready || timed_out;
                            PSLVERR        = !fifo_out_ready && timed_out;
                            fifo_out_valid = 1'b1;
                        end
                    end
                    ADDR_DIN: PSLVERR = 1'b1;
                    default:  PSLVERR = 1'b1;
                endcase
            end else begin
                case (PADDR)
                    ADDR_CTRL: PRDATA = ctrl_reg;
                    ADDR_STAT: begin
                        PRDATA[COUNT_WIDTH:0]                   = total_count;
                        PRDATA[2*COUNT_WIDTH:COUNT_WIDTH+1]     = count_out;
                        PRDATA[3*COUNT_WIDTH:2*COUNT_WIDTH+1]   = count_in;
                    end
                    ADDR_DOUT: PSLVERR = 1'b1;
                    ADDR_DIN: begin
                        if (fifo_flush)
                            PSLVERR = 1'b1;
                        else begin
                            PREADY        = fifo_in_valid || timed_out;
                            PSLVERR       = !fifo_in_valid && timed_out;
                            PRDATA        = fifo_in_valid ? fifo_in_data : '0;
                            fifo_in_ready = fifo_in_valid;
                        end
                    end
                    default: PSLVERR = 1'b1;
                endcase
            end
        end
    end

    // CTRL register: only bit 0 implemented
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            ctrl_reg <= '0;
        else if (apb_transfer_done && PWRITE && PADDR == ADDR_CTRL && !PSLVERR) begin
            ctrl_reg    <= '0;
            ctrl_reg[0] <= PWDATA[0];
        end
    end

    // Count how long flush has been held (saturates at FLUSH_MIN)
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            flush_cnt <= '0;
        else if (!fifo_flush)
            flush_cnt <= '0;
        else if (int'(flush_cnt) < FLUSH_MIN)
            flush_cnt <= flush_cnt + 1'b1;
    end

    // Count wait states of the current transfer
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            wait_cnt <= '0;
        else if (!access || PREADY)
            wait_cnt <= '0;
        else if (!timed_out)
            wait_cnt <= wait_cnt + 1'b1;
    end

`ifndef SYNTHESIS
`ifndef __ICARUS__
    property apb_psel_check;
        @(posedge PCLK) disable iff (!PRESETn) PENABLE |-> PSEL;
    endproperty
    assert property (apb_psel_check)
    else $error("APB ERROR: PENABLE asserted while PSEL is LOW");

    property apb_setup_check;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL && !PENABLE) |=> (PSEL && PENABLE);
    endproperty
    assert property (apb_setup_check)
    else $error("APB ERROR: SETUP phase not followed by ACCESS");

    property apb_access_check;
        @(posedge PCLK) disable iff (!PRESETn)
        $rose(PENABLE) |-> $past(PSEL && !PENABLE);
    endproperty
    assert property (apb_access_check)
    else $error("APB ERROR: ACCESS started without SETUP");

    property apb_wait_stability_check;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL && PENABLE && !PREADY)
        |=> (PSEL && PENABLE && $stable({PADDR, PWRITE}) &&
             (!PWRITE || $stable(PWDATA)));
    endproperty
    assert property (apb_wait_stability_check)
    else $error("APB ERROR: Address/control changed during wait state");

    property apb_access_end_check;
        @(posedge PCLK) disable iff (!PRESETn)
        (PSEL && PENABLE && PREADY) |=> !PENABLE;
    endproperty
    assert property (apb_access_end_check)
    else $error("APB ERROR: ACCESS not terminated after completion");
`endif
`endif

    initial begin
        if (AW < 2)
            $fatal(1, "AW must be at least 2");
        if (DW < 3*COUNT_WIDTH + 1)
            $fatal(1, "DW too small for STAT register fields");
    end

endmodule
