`timescale 1ns/1ps
module tb_conv_mac_3x3;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg in_valid = 1'b0;
    reg [71:0] pixels_flat = 72'd0;
    reg [71:0] weights_flat = 72'd0;

    wire out_valid;
    wire signed [31:0] result;

    conv_mac_3x3 dut (
        .clk(clk),
        .rst(rst),
        .in_valid(in_valid),
        .pixels_flat(pixels_flat),
        .weights_flat(weights_flat),
        .out_valid(out_valid),
        .result(result)
    );

    always #10 clk = ~clk;

    initial begin
        $dumpfile("/tmp/conv_mac_3x3.vcd");
        $dumpvars(0, tb_conv_mac_3x3);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        // Kasus 1: 9 perkalian 1 x 1 menghasilkan 9.
        pixels_flat = {9{8'd1}};
        weights_flat = {9{8'd1}};
        in_valid = 1'b1;

        @(negedge clk);
        in_valid = 1'b0;

        if (out_valid !== 1'b1)
            $fatal(1, "Kasus 1: out_valid tidak aktif");
        if (result !== 32'sd9)
            $fatal(1, "Kasus 1: result salah, didapat %0d", result);

        // Kasus 2: 9 perkalian 255 x -128 menghasilkan -293760.
        pixels_flat = {9{8'd255}};
        weights_flat = {9{8'h80}};
        in_valid = 1'b1;

        @(negedge clk);
        in_valid = 1'b0;

        if (out_valid !== 1'b1)
            $fatal(1, "Kasus 2: out_valid tidak aktif");
        if (result !== -32'sd293760)
            $fatal(1, "Kasus 2: result salah, didapat %0d", result);

        @(negedge clk);
        if (out_valid !== 1'b0)
            $fatal(1, "out_valid seharusnya kembali nonaktif");

        $display("PASS: conv_mac_3x3");
        $finish;
    end

endmodule
