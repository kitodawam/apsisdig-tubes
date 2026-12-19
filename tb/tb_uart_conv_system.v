`timescale 1ns/1ps

module tb_uart_conv_system;

    localparam integer CLKS_PER_BIT = 16;
    localparam integer BIT_TIME_NS = CLKS_PER_BIT * 20;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg uart_rx_pin = 1'b1;

    wire uart_tx_pin;
    wire busy;
    wire frame_done;

wire rx_error;

    wire [7:0] monitor_data;
    wire monitor_valid;
    wire monitor_framing_error;

    reg [31:0] expected [0:195];

    integer i;
    integer tx_byte_count = 0;
    reg [31:0] expected_word;
    reg [7:0] expected_byte;

    uart_conv_system #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) dut (
        .clk(clk),
        .rst(rst),
        .uart_rx_pin(uart_rx_pin),
        .uart_tx_pin(uart_tx_pin),
        .busy(busy),
        .frame_done(frame_done),
.rx_error(rx_error)
    );

    // UART RX tambahan di testbench untuk decode pin TX DUT.
    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) tx_monitor (
        .clk(clk),
        .rst(rst),
        .rx(uart_tx_pin),
        .data_out(monitor_data),
        .data_valid(monitor_valid),
        .framing_error(monitor_framing_error)
    );

    always #10 clk = ~clk;

    always @(posedge clk) begin
        if (monitor_valid) begin
            if (tx_byte_count >= 784)
                $fatal(1, "DUT mengirim lebih dari 784 byte");

            expected_word = expected[tx_byte_count / 4];

            case (tx_byte_count % 4)
                0: expected_byte = expected_word[7:0];
                1: expected_byte = expected_word[15:8];
                2: expected_byte = expected_word[23:16];
                3: expected_byte = expected_word[31:24];
            endcase

            if (monitor_data !== expected_byte)
                $fatal(1, "Byte TX ke-%0d salah: didapat %h, expected %h",
                       tx_byte_count, monitor_data, expected_byte);

            tx_byte_count = tx_byte_count + 1;
        end

        if (monitor_framing_error)
            $fatal(1, "UART TX menghasilkan framing error");
    end

    task send_uart_byte;
        input [7:0] value;
        integer bit_num;
        begin
            uart_rx_pin = 1'b0;  // start bit
            #(BIT_TIME_NS);

            for (bit_num = 0; bit_num < 8; bit_num = bit_num + 1) begin
                uart_rx_pin = value[bit_num];
                #(BIT_TIME_NS);
            end

            uart_rx_pin = 1'b1;  // stop bit
            #(BIT_TIME_NS);
        end
    endtask

    initial begin
        $dumpfile("/tmp/uart_conv_system.vcd");
        $dumpvars(0, tb_uart_conv_system);
        $readmemh("tb/ramp_expected.mem", expected);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        send_uart_byte(8'hA5);

        for (i = 0; i < 9; i = i + 1)
            send_uart_byte(8'd1);

        for (i = 0; i < 256; i = i + 1)
            send_uart_byte(i);

        wait (frame_done == 1'b1);
        #1;

        if (tx_byte_count != 784)
            $fatal(1, "Jumlah byte hasil salah: %0d", tx_byte_count);

        if (busy !== 1'b0)
            $fatal(1, "busy masih aktif setelah frame selesai");

        $display("PASS: transaksi UART lengkap, 266 byte masuk, 784 byte keluar");
        $finish;
    end

    initial begin
        #5000000;
        $fatal(1, "Timeout menunggu transaksi UART selesai");
    end

endmodule
