
module uart_rx #(
    parameter [15:0] CLKS_PER_BIT = 16'd434
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       rx,
    output reg  [7:0] data_out,
    output reg        data_valid,
    output reg        framing_error
);

    localparam [1:0] ST_IDLE  = 2'd0;
    localparam [1:0] ST_START = 2'd1;
    localparam [1:0] ST_DATA  = 2'd2;
    localparam [1:0] ST_STOP  = 2'd3;
localparam [15:0] FULL_BIT_LAST = CLKS_PER_BIT - 16'd1;
localparam [15:0] HALF_BIT_LAST = (CLKS_PER_BIT >> 1) - 16'd1;
    reg [1:0] state;
    reg [15:0] baud_count;
    reg [2:0] bit_index;
    reg [7:0] data_shift;

    // Sinkronisasi pin serial asynchronous ke clock sistem.
    reg rx_meta;
    reg rx_sync;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state         <= ST_IDLE;
            baud_count    <= 16'd0;
            bit_index     <= 3'd0;
            data_shift    <= 8'd0;
            data_out      <= 8'd0;
            data_valid    <= 1'b0;
            framing_error <= 1'b0;
        end else begin
            data_valid    <= 1'b0;
            framing_error <= 1'b0;

            case (state)
                ST_IDLE: begin
                    baud_count <= 16'd0;
                    bit_index  <= 3'd0;

                    if (!rx_sync)
                        state <= ST_START;
                end

                ST_START: begin
                    if (baud_count == HALF_BIT_LAST) begin
                        baud_count <= 16'd0;

                        if (!rx_sync)
                            state <= ST_DATA;
                        else
                            state <= ST_IDLE;
                    end else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                ST_DATA: begin
                    if (baud_count == FULL_BIT_LAST) begin
                        baud_count <= 16'd0;
                        data_shift[bit_index] <= rx_sync;

                        if (bit_index == 3'd7) begin
                            state <= ST_STOP;
                        end else begin
                            bit_index <= bit_index + 1'b1;
                        end
                    end else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                ST_STOP: begin
                    if (baud_count == FULL_BIT_LAST) begin
                        baud_count <= 16'd0;
                        state <= ST_IDLE;

                        if (rx_sync) begin
                            data_out   <= data_shift;
                            data_valid <= 1'b1;
                        end else begin
                            framing_error <= 1'b1;
                        end
                    end else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                default: begin
                    state      <= ST_IDLE;
                    baud_count <= 16'd0;
                end
            endcase
        end
    end

endmodule
