
module uart_tx #(
    parameter [15:0] CLKS_PER_BIT = 16'd434
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       tx_start,
    input  wire [7:0] data_in,
    output reg        tx,
    output reg        tx_busy,
    output reg        tx_done
);

    localparam [1:0] ST_IDLE  = 2'd0;
    localparam [1:0] ST_START = 2'd1;
    localparam [1:0] ST_DATA  = 2'd2;
    localparam [1:0] ST_STOP  = 2'd3;
localparam [15:0] FULL_BIT_LAST = CLKS_PER_BIT - 16'd1;
    reg [1:0] state;
    reg [15:0] baud_count;
    reg [2:0] bit_index;
    reg [7:0] data_shift;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= ST_IDLE;
            baud_count <= 16'd0;
            bit_index  <= 3'd0;
            data_shift <= 8'd0;
            tx         <= 1'b1;
            tx_busy    <= 1'b0;
            tx_done    <= 1'b0;
        end else begin
            tx_done <= 1'b0;

            case (state)
                ST_IDLE: begin
                    tx         <= 1'b1;
                    tx_busy    <= 1'b0;
                    baud_count <= 16'd0;
                    bit_index  <= 3'd0;

                    if (tx_start) begin
                        data_shift <= data_in;
                        tx         <= 1'b0;
                        tx_busy    <= 1'b1;
                        state      <= ST_START;
                    end
                end

                ST_START: begin
                    tx      <= 1'b0;
                    tx_busy <= 1'b1;

                    if (baud_count == FULL_BIT_LAST) begin
                        baud_count <= 16'd0;
                        bit_index  <= 3'd0;
                        tx         <= data_shift[0];
                        state      <= ST_DATA;
                    end else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                ST_DATA: begin
                    tx      <= data_shift[bit_index];
                    tx_busy <= 1'b1;

                    if (baud_count == FULL_BIT_LAST) begin
                        baud_count <= 16'd0;

                        if (bit_index == 3'd7) begin
                            tx    <= 1'b1;
                            state <= ST_STOP;
                        end else begin
                            bit_index <= bit_index + 1'b1;
                            tx <= data_shift[bit_index + 1'b1];
                        end
                    end else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                ST_STOP: begin
                    tx      <= 1'b1;
                    tx_busy <= 1'b1;

                    if (baud_count == FULL_BIT_LAST) begin
                        baud_count <= 16'd0;
                        state      <= ST_IDLE;
                        tx_busy    <= 1'b0;
                        tx_done    <= 1'b1;
                    end else begin
                        baud_count <= baud_count + 1'b1;
                    end
                end

                default: begin
                    state      <= ST_IDLE;
                    baud_count <= 16'd0;
                    tx         <= 1'b1;
                    tx_busy    <= 1'b0;
                end
            endcase
        end
    end

endmodule
