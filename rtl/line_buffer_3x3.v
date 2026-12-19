
module line_buffer_3x3 (
    input  wire        clk,
    input  wire        rst,
    input  wire        pixel_valid,
    input  wire [7:0]  pixel_in,
    output reg         window_valid,
    output reg  [71:0] window_flat,
    output reg         frame_done
);

    reg [3:0] x_count;
    reg [3:0] y_count;

    reg [7:0] line1 [0:15];
    reg [7:0] line2 [0:15];

    reg [7:0] top_prev2, top_prev1;
    reg [7:0] mid_prev2, mid_prev1;
    reg [7:0] bot_prev2, bot_prev1;

    wire [7:0] top_current;
    wire [7:0] mid_current;
    wire [7:0] bot_current;

    assign top_current = line2[x_count];
    assign mid_current = line1[x_count];
    assign bot_current = pixel_in;

    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_count      <= 4'd0;
            y_count      <= 4'd0;
            window_valid <= 1'b0;
            window_flat  <= 72'd0;
            frame_done   <= 1'b0;

            top_prev2 <= 8'd0;
            top_prev1 <= 8'd0;
            mid_prev2 <= 8'd0;
            mid_prev1 <= 8'd0;
            bot_prev2 <= 8'd0;
            bot_prev1 <= 8'd0;

            for (i = 0; i < 16; i = i + 1) begin
                line1[i] <= 8'd0;
                line2[i] <= 8'd0;
            end
        end else begin
            window_valid <= 1'b0;
            frame_done   <= 1'b0;

            if (pixel_valid) begin
                if ((x_count >= 4'd2) && (y_count >= 4'd2)) begin
                    window_valid <= 1'b1;

                    // Lane 0 adalah kiri-atas; lane 8 adalah kanan-bawah.
                    window_flat <= {
                        bot_current, bot_prev1, bot_prev2,
                        mid_current, mid_prev1, mid_prev2,
                        top_current, top_prev1, top_prev2
                    };
                end

                // Ambil nilai baris lama sebelum memperbarui penyimpan baris.
                line2[x_count] <= line1[x_count];
                line1[x_count] <= pixel_in;

                // Awal baris: buang riwayat horizontal dari baris sebelumnya.
                if (x_count == 4'd0) begin
                    top_prev2 <= 8'd0;
                    top_prev1 <= top_current;
                    mid_prev2 <= 8'd0;
                    mid_prev1 <= mid_current;
                    bot_prev2 <= 8'd0;
                    bot_prev1 <= bot_current;
                end else begin
                    top_prev2 <= top_prev1;
                    top_prev1 <= top_current;
                    mid_prev2 <= mid_prev1;
                    mid_prev1 <= mid_current;
                    bot_prev2 <= bot_prev1;
                    bot_prev1 <= bot_current;
                end

                if (x_count == 4'd15) begin
                    x_count <= 4'd0;

                    if (y_count == 4'd15) begin
                        y_count    <= 4'd0;
                        frame_done <= 1'b1;
                    end else begin
                        y_count <= y_count + 1'b1;
                    end
                end else begin
                    x_count <= x_count + 1'b1;
                end
            end
        end
    end

endmodule
