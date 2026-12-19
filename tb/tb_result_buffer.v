`timescale 1ns/1ps

module tb_result_buffer;

    reg clk = 1'b0;
    reg rst = 1'b1;

    reg wr_en = 1'b0;
    reg [7:0] wr_addr = 8'd0;
    reg [31:0] wr_data = 32'd0;

    reg rd_en = 1'b0;
    reg [7:0] rd_addr = 8'd0;
    wire [31:0] rd_data;
    wire rd_valid;

    result_buffer dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .rd_en(rd_en),
        .rd_addr(rd_addr),
        .rd_data(rd_data),
        .rd_valid(rd_valid)
    );

    always #10 clk = ~clk;

    task write_word;
        input [7:0] address;
        input [31:0] value;
        begin
            @(negedge clk);
            wr_en = 1'b1;
            wr_addr = address;
            wr_data = value;

            @(negedge clk);
            wr_en = 1'b0;
        end
    endtask

    task check_word;
        input [7:0] address;
        input [31:0] expected;
        begin
            @(negedge clk);
            rd_addr = address;
            rd_en = 1'b1;

            @(negedge clk);
            rd_en = 1'b0;

            @(posedge clk);
            #1;

            if (rd_valid !== 1'b1)
                $fatal(1, "rd_valid tidak aktif untuk alamat %0d", address);

            if (rd_data !== expected)
                $fatal(1, "Alamat %0d: didapat %h, expected %h",
                       address, rd_data, expected);
        end
    endtask

    initial begin
        $dumpfile("/tmp/result_buffer.vcd");
        $dumpvars(0, tb_result_buffer);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        write_word(8'd0,   32'h80000001);
        write_word(8'd97,  32'h12345678);
        write_word(8'd195, 32'hDEADBEEF);

        check_word(8'd0,   32'h80000001);
        check_word(8'd97,  32'h12345678);
        check_word(8'd195, 32'hDEADBEEF);
        check_word(8'd196, 32'd0);

        $display("PASS: result_buffer dengan rd_valid");
        $finish;
    end

endmodule
