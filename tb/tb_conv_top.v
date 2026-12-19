`timescale 1ns/1ps

module tb_conv_top;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg pixel_valid = 1'b0;
    reg [7:0] pixel_in = 8'd0;
    reg [71:0] weights_flat = {9{8'd1}};

    wire result_valid;
    wire signed [31:0] result;
    wire frame_done;

    integer idx;
    integer result_count = 0;
reg [31:0] expected [0:195];

    conv_top dut (
        .clk(clk),
        .rst(rst),
        .pixel_valid(pixel_valid),
        .pixel_in(pixel_in),
        .weights_flat(weights_flat),
        .result_valid(result_valid),
        .result(result),
        .frame_done(frame_done)
    );

    always #10 clk = ~clk;

    always @(negedge clk) begin
        if (result_valid) begin
            result_count = result_count + 1;

if (result_count > 196)
    $fatal(1, "Terlalu banyak hasil");

if (result !== expected[result_count - 1])
    $fatal(1, "Output ke-%0d salah: didapat %0d, expected %0d",
           result_count - 1, result,
           $signed(expected[result_count - 1]));

            if (result_count == 1 && result !== 32'sd153)
                $fatal(1, "Hasil pertama salah: %0d", result);

            if (result_count == 196 && result !== 32'sd2142)
                $fatal(1, "Hasil terakhir salah: %0d", result);
        end
    end

    initial begin
        $dumpfile("/tmp/conv_top.vcd");
        $dumpvars(0, tb_conv_top);
$readmemh("tb/ramp_expected.mem", expected);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        for (idx = 0; idx < 256; idx = idx + 1) begin
            pixel_in = idx;
            pixel_valid = 1'b1;
            @(negedge clk);
        end

        pixel_valid = 1'b0;

        if (frame_done !== 1'b1)
            $fatal(1, "frame_done tidak aktif setelah 256 piksel");

        // Beri waktu untuk mengeluarkan hasil pipeline terakhir.
        repeat (2) @(negedge clk);

        if (result_count != 196)
            $fatal(1, "Jumlah hasil salah: %0d", result_count);

        $display("PASS: conv_top, jumlah hasil = %0d", result_count);
        $finish;
    end

endmodule
