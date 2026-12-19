
module conv_frame_controller (
    input  wire        clk,
    input  wire        rst,

    input  wire [7:0]  rx_data,
    input  wire        rx_valid,

input  wire signed [31:0] result_data,
input  wire        result_valid,
input  wire        core_frame_done,
input  wire        tx_complete,

    output reg  [71:0] weights_flat,
    output wire [7:0]  pixel_in,
    output wire        pixel_valid,

    output wire [7:0]  result_wr_addr,
    output wire [31:0] result_wr_data,
    output wire        result_wr_en,

    output reg         results_ready,
    output reg         busy,
    output reg         frame_done
);

    localparam [2:0] ST_IDLE          = 3'd0;
    localparam [2:0] ST_WEIGHTS       = 3'd1;
    localparam [2:0] ST_PIXELS        = 3'd2;
    localparam [2:0] ST_DRAIN         = 3'd3;
    localparam [2:0] ST_BUFFER_SETTLE = 3'd4;
    localparam [2:0] ST_WAIT_TX       = 3'd5;

    reg [2:0] state;
    reg [3:0] weight_count;
    reg [7:0] pixel_count;
    reg [7:0] result_count;

    assign pixel_in    = rx_data;
    assign pixel_valid = (state == ST_PIXELS) && rx_valid;

    // Simpan hasil saat core mengeluarkannya.
    assign result_wr_en   = result_valid &&
                            ((state == ST_PIXELS) || (state == ST_DRAIN));
    assign result_wr_addr = result_count;
    assign result_wr_data = result_data;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state         <= ST_IDLE;
            weights_flat  <= 72'd0;
            weight_count  <= 4'd0;
            pixel_count   <= 8'd0;
            result_count  <= 8'd0;
            results_ready <= 1'b0;
            busy          <= 1'b0;
            frame_done    <= 1'b0;
        end else begin
            frame_done <= 1'b0;

            case (state)
                ST_IDLE: begin
                    results_ready <= 1'b0;

                    if (rx_valid && (rx_data == 8'hA5)) begin
                        weights_flat <= 72'd0;
                        weight_count <= 4'd0;
                        pixel_count  <= 8'd0;
                        result_count <= 8'd0;
                        busy         <= 1'b1;
                        state        <= ST_WEIGHTS;
                    end
                end

                ST_WEIGHTS: begin
                    if (rx_valid) begin
                        // Byte bobot pertama masuk ke lane [7:0].
                        weights_flat[weight_count*8 +: 8] <= rx_data;

                        if (weight_count == 4'd8) begin
                            pixel_count <= 8'd0;
                            state       <= ST_PIXELS;
                        end else begin
                            weight_count <= weight_count + 1'b1;
                        end
                    end
                end

ST_PIXELS: begin
    if (rx_valid) begin
        if (pixel_count == 8'd255)
            pixel_count <= 8'd0;
        else
            pixel_count <= pixel_count + 1'b1;
    end

    if (core_frame_done)
        state <= ST_DRAIN;

    if (result_valid)
        result_count <= result_count + 1'b1;
end

                ST_DRAIN: begin
                    if (result_valid) begin
                        if (result_count == 8'd195) begin
                            state <= ST_BUFFER_SETTLE;
                        end else begin
                            result_count <= result_count + 1'b1;
                        end
                    end
                end

                // Beri waktu satu siklus agar penulisan hasil terakhir selesai.
                ST_BUFFER_SETTLE: begin
                    results_ready <= 1'b1;
                    state         <= ST_WAIT_TX;
                end

                ST_WAIT_TX: begin
                    if (tx_complete) begin
                        results_ready <= 1'b0;
                        busy          <= 1'b0;
                        frame_done    <= 1'b1;
                        state         <= ST_IDLE;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                    busy  <= 1'b0;
                end
            endcase
        end
    end

endmodule
