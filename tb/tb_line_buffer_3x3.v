`timescale 1ns/1ps

module tb_line_buffer_3x3;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg pixel_valid = 1'b0;
    reg [7:0] pixel_in = 8'd0;

    wire window_valid;
    wire [71:0] window_flat;
    wire frame_done;

    integer idx;
    integer window_count = 0;

    line_buffer_3x3 dut (
        .clk(clk),
        .rst(rst),
        .pixel_valid(pixel_valid),
        .pixel_in(pixel_in),
        .window_valid(window_valid),
        .window_flat(window_flat),
        .frame_done(frame_done)
    );

    always #10 clk = ~clk;

    initial begin
        $dumpfile("/tmp/line_buffer_3x3.vcd");
        $dumpvars(0, tb_line_buffer_3x3);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        // Kirim 256 piksel: 0, 1, 2, ..., 255.
        for (idx = 0; idx < 256; idx = idx + 1) begin
            pixel_in = idx;
            pixel_valid = 1'b1;
            @(negedge clk);

            if (window_valid) begin
                window_count = window_count + 1;

                if (window_count == 1 &&
                    window_flat !== 72'h222120121110020100)
                    $fatal(1, "Jendela pertama salah: %h", window_flat);

                if (window_count == 196 &&
                    window_flat !== 72'hFFFEFDEFEEEDDFDEDD)
                    $fatal(1, "Jendela terakhir salah: %h", window_flat);
            end
        end

        pixel_valid = 1'b0;

        if (window_count != 196)
            $fatal(1, "Jumlah window salah: %0d", window_count);

        if (frame_done !== 1'b1)
            $fatal(1, "frame_done tidak aktif pada piksel ke-256");

        @(negedge clk);
        if (window_valid !== 1'b0 || frame_done !== 1'b0)
            $fatal(1, "window_valid/frame_done seharusnya hanya berupa pulse");

        $display("PASS: line_buffer_3x3, jumlah window = %0d", window_count);
        $finish;
    end

endmodule
