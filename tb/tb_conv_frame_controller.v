`timescale 1ns/1ps

module tb_conv_frame_controller;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg [7:0] rx_data = 8'd0;
    reg rx_valid = 1'b0;
    reg tx_complete = 1'b0;

    reg result_rd_en = 1'b0;

    wire [71:0] weights_flat;
    wire [7:0] pixel_in;
    wire pixel_valid;

    wire result_valid;
    wire signed [31:0] result_data;
    wire core_frame_done;

    wire [7:0] result_wr_addr;
    wire [31:0] result_wr_data;
    wire result_wr_en;

    wire results_ready;
    wire busy;
    wire frame_done;

    reg [7:0] result_rd_addr = 8'd0;
    wire [31:0] result_rd_data;
    wire result_rd_valid;

    reg [31:0] expected [0:195];

    integer i;
    integer pixel_count = 0;
    integer write_count = 0;

    conv_frame_controller controller (
        .clk(clk),
        .rst(rst),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .result_data(result_data),
        .result_valid(result_valid),
        .core_frame_done(core_frame_done),
        .tx_complete(tx_complete),
        .weights_flat(weights_flat),
        .pixel_in(pixel_in),
        .pixel_valid(pixel_valid),
        .result_wr_addr(result_wr_addr),
        .result_wr_data(result_wr_data),
        .result_wr_en(result_wr_en),
        .results_ready(results_ready),
        .busy(busy),
        .frame_done(frame_done)
    );

    conv_top core (
        .clk(clk),
        .rst(rst),
        .pixel_valid(pixel_valid),
        .pixel_in(pixel_in),
        .weights_flat(weights_flat),
        .result_valid(result_valid),
        .result(result_data),
        .frame_done(core_frame_done)
    );

    result_buffer buffer (
        .clk(clk),
        .rst(rst),
        .wr_en(result_wr_en),
        .wr_addr(result_wr_addr),
        .wr_data(result_wr_data),
        .rd_en(result_rd_en),
        .rd_addr(result_rd_addr),
        .rd_data(result_rd_data),
        .rd_valid(result_rd_valid)
    );

    always #10 clk = ~clk;

    always @(posedge clk) begin
        if (pixel_valid)
            pixel_count = pixel_count + 1;

        if (result_wr_en) begin
            if (write_count > 195)
                $fatal(1, "Terlalu banyak hasil ditulis");

            if (result_wr_addr !== write_count[7:0])
                $fatal(1, "Alamat hasil salah: %0d, expected %0d",
                       result_wr_addr, write_count);

            if (result_wr_data !== expected[write_count])
                $fatal(1, "Hasil ke-%0d salah: didapat %0d, expected %0d",
                       write_count, $signed(result_wr_data),
                       $signed(expected[write_count]));

            write_count = write_count + 1;
        end
    end

    task send_byte;
        input [7:0] value;
        begin
            @(negedge clk);
            rx_data = value;
            rx_valid = 1'b1;

            @(negedge clk);
            rx_valid = 1'b0;
        end
    endtask

    task check_buffer_word;
        input [7:0] address;
        input [31:0] expected_value;
        begin
            @(negedge clk);
            result_rd_addr = address;
            result_rd_en = 1'b1;

            @(negedge clk);
            result_rd_en = 1'b0;

            wait (result_rd_valid == 1'b1);
            #1;

            if (result_rd_data !== expected_value)
                $fatal(1, "Buffer alamat %0d salah: didapat %0d, expected %0d",
                       address, $signed(result_rd_data),
                       $signed(expected_value));
        end
    endtask

    initial begin
        $dumpfile("/tmp/conv_frame_controller.vcd");
        $dumpvars(0, tb_conv_frame_controller);
        $readmemh("tb/ramp_expected.mem", expected);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        send_byte(8'hA5);

        for (i = 0; i < 9; i = i + 1)
            send_byte(8'd1);

        for (i = 0; i < 256; i = i + 1)
            send_byte(i);

        wait (results_ready == 1'b1);

        if (pixel_count != 256)
            $fatal(1, "Jumlah piksel salah: %0d", pixel_count);

        if (write_count != 196)
            $fatal(1, "Jumlah hasil tersimpan salah: %0d", write_count);

        if (weights_flat !== {9{8'd1}})
            $fatal(1, "Bobot yang diterima salah: %h", weights_flat);

        check_buffer_word(8'd0, expected[0]);
        check_buffer_word(8'd195, expected[195]);

        @(negedge clk);
        tx_complete = 1'b1;

        @(negedge clk);
        tx_complete = 1'b0;

        if (frame_done !== 1'b1)
            $fatal(1, "frame_done tidak aktif setelah tx_complete");

        if (busy !== 1'b0)
            $fatal(1, "busy seharusnya nonaktif setelah transaksi selesai");

        $display("PASS: FSM menerima frame dan menyimpan 196 hasil");
        $finish;
    end

endmodule
