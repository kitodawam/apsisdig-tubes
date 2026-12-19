`timescale 1ns/1ps

module tb_result_serializer;

reg rst = 1'b1;
wire rd_en;
wire rd_valid;

    reg clk = 1'b0;
 
    reg results_ready = 1'b0;

    reg wr_en = 1'b0;
    reg [7:0] wr_addr = 8'd0;
    reg [31:0] wr_data = 32'd0;

    wire [7:0] rd_addr;
    wire [31:0] rd_data;

    reg tx_busy = 1'b0;
    reg tx_done = 1'b0;
    wire [7:0] tx_data;
    wire tx_start;
    wire tx_complete;

    reg [31:0] expected [0:195];

    integer i;
    integer captured_count = 0;
    integer wait_count = 0;
    reg [31:0] expected_word;
    reg [7:0] expected_byte;

    result_buffer buffer (
        .clk(clk),
        .wr_en(wr_en),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .rd_addr(rd_addr),
        .rd_data(rd_data),
.rst(rst),
.rd_en(rd_en),
.rd_valid(rd_valid)
    );

    result_serializer serializer (
        .clk(clk),
        .rst(rst),
        .results_ready(results_ready),
        .result_rd_data(rd_data),
        .result_rd_addr(rd_addr),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .tx_data(tx_data),
        .tx_start(tx_start),
        .tx_complete(tx_complete),
.result_rd_valid(rd_valid),
.result_rd_en(rd_en)
    );

    always #10 clk = ~clk;

    function [31:0] make_pattern;
        input [7:0] idx;
        begin
            make_pattern = {8'hA5, 8'hC3, idx, (idx ^ 8'h5A)};
        end
    endfunction

    // Pemancar tiruan: catat setiap byte dan beri tx_done beberapa siklus kemudian.
    always @(posedge clk) begin
        tx_done <= 1'b0;

        if (tx_start) begin
            if (tx_busy)
                $fatal(1, "tx_start muncul saat transmitter masih busy");

            if (captured_count >= 784)
                $fatal(1, "Terlalu banyak byte dikirim");

            expected_word = expected[captured_count / 4];

            case (captured_count % 4)
                0: expected_byte = expected_word[7:0];
                1: expected_byte = expected_word[15:8];
                2: expected_byte = expected_word[23:16];
                3: expected_byte = expected_word[31:24];
            endcase

            if (tx_data !== expected_byte)
                $fatal(1, "Byte ke-%0d salah: didapat %h, expected %h",
                       captured_count, tx_data, expected_byte);

            captured_count = captured_count + 1;
            tx_busy <= 1'b1;
            wait_count <= 2;
        end else if (tx_busy) begin
            if (wait_count == 0) begin
                tx_busy <= 1'b0;
                tx_done <= 1'b1;
            end else begin
                wait_count <= wait_count - 1;
            end
        end
    end

    initial begin
        $dumpfile("/tmp/result_serializer.vcd");
        $dumpvars(0, tb_result_serializer);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        // Isi buffer dengan kata yang byte-byte-nya mudah dibedakan.
        for (i = 0; i < 196; i = i + 1) begin
            @(negedge clk);
            wr_en = 1'b1;
            wr_addr = i;
            wr_data = make_pattern(i);
            expected[i] = make_pattern(i);

            @(negedge clk);
            wr_en = 1'b0;
        end

        results_ready = 1'b1;

        wait (tx_complete == 1'b1);
        #1;

        if (captured_count != 784)
            $fatal(1, "Jumlah byte salah: %0d", captured_count);

        $display("PASS: serializer mengirim 784 byte little-endian");
        results_ready = 1'b0;
        #40;
        $finish;
    end

    initial begin
        #200000;
        $fatal(1, "Timeout menunggu serializer");
    end

endmodule
