module result_serializer (
    input  wire        clk,
    input  wire        rst,
    input  wire        results_ready,

    input  wire [31:0] result_rd_data,
    input  wire        result_rd_valid,
    output wire        result_rd_en,
    output wire [7:0]  result_rd_addr,

    input  wire        tx_busy,
    input  wire        tx_done,
    output reg  [7:0]  tx_data,
    output reg         tx_start,
    output reg         tx_complete
);

    localparam [2:0] ST_IDLE     = 3'd0;
    localparam [2:0] ST_READ_REQ = 3'd1;
    localparam [2:0] ST_READ_WAIT= 3'd2;
    localparam [2:0] ST_LOAD     = 3'd3;
    localparam [2:0] ST_WAIT_TX  = 3'd4;
    localparam [2:0] ST_DONE     = 3'd5;

    reg [2:0] state;
    reg [7:0] word_index;
    reg [1:0] byte_index;
    reg [31:0] word_latch;

    assign result_rd_en   = (state == ST_READ_REQ);
    assign result_rd_addr = word_index;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= ST_IDLE;
            word_index   <= 8'd0;
            byte_index   <= 2'd0;
            word_latch   <= 32'd0;
            tx_data      <= 8'd0;
            tx_start     <= 1'b0;
            tx_complete  <= 1'b0;
        end else begin
            tx_start    <= 1'b0;
            tx_complete <= 1'b0;

            case (state)
                ST_IDLE: begin
                    if (results_ready) begin
                        word_index <= 8'd0;
                        state      <= ST_READ_REQ;
                    end
                end

                ST_READ_REQ: begin
                    // result_rd_en aktif selama state ini.
                    state <= ST_READ_WAIT;
                end

                ST_READ_WAIT: begin
                    if (result_rd_valid) begin
                        word_latch <= result_rd_data;
                        byte_index <= 2'd0;
                        state      <= ST_LOAD;
                    end
                end

                ST_LOAD: begin
                    if (!tx_busy) begin
                        case (byte_index)
                            2'd0: tx_data <= word_latch[7:0];
                            2'd1: tx_data <= word_latch[15:8];
                            2'd2: tx_data <= word_latch[23:16];
                            2'd3: tx_data <= word_latch[31:24];
                        endcase

                        tx_start <= 1'b1;
                        state    <= ST_WAIT_TX;
                    end
                end

                ST_WAIT_TX: begin
                    if (tx_done) begin
                        if (byte_index == 2'd3) begin
                            if (word_index == 8'd195) begin
                                tx_complete <= 1'b1;
                                state       <= ST_DONE;
                            end else begin
                                word_index <= word_index + 1'b1;
                                state      <= ST_READ_REQ;
                            end
                        end else begin
                            byte_index <= byte_index + 1'b1;
                            state      <= ST_LOAD;
                        end
                    end
                end

                ST_DONE: begin
                    if (!results_ready)
                        state <= ST_IDLE;
                end

                default: begin
                    state <= ST_IDLE;
                end
            endcase
        end
    end

endmodule
