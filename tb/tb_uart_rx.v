`timescale 1ns/1ps

module tb_uart_rx;

    localparam integer CLKS_PER_BIT = 16;
    localparam integer BIT_TIME_NS = CLKS_PER_BIT * 20;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg rx = 1'b1;

    wire [7:0] data_out;
    wire data_valid;
    wire framing_error;

    integer rx_count = 0;
    integer framing_count = 0;
    reg [7:0] received = 8'd0;

    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) dut (
        .clk(clk),
        .rst(rst),
        .rx(rx),
        .data_out(data_out),
        .data_valid(data_valid),
        .framing_error(framing_error)
    );

    always #10 clk = ~clk;

    always @(posedge clk) begin
        if (data_valid) begin
            rx_count = rx_count + 1;
            received = data_out;
        end

        if (framing_error)
            framing_count = framing_count + 1;
    end

    task send_uart_byte;
        input [7:0] value;
        integer bit_num;
        begin
            rx = 1'b0;  // start bit
            #(BIT_TIME_NS);

            for (bit_num = 0; bit_num < 8; bit_num = bit_num + 1) begin
                rx = value[bit_num];
                #(BIT_TIME_NS);
            end

            rx = 1'b1;  // stop bit
            #(BIT_TIME_NS);
        end
    endtask

    initial begin
        $dumpfile("/tmp/uart_rx.vcd");
        $dumpvars(0, tb_uart_rx);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        @(negedge clk);
        send_uart_byte(8'h96);
        repeat (4) @(posedge clk);

        if (rx_count != 1)
            $fatal(1, "Jumlah byte diterima salah: %0d", rx_count);

        if (received !== 8'h96)
            $fatal(1, "Byte salah: didapat %h, expected 96", received);

        if (framing_count != 0)
            $fatal(1, " framing_error aktif");

        $display("PASS: uart_rx menerima byte 0x%h", received);
        $finish;
    end

endmodule
