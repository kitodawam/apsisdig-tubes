`timescale 1ns/1ps

module tb_uart_tx;

    localparam integer CLKS_PER_BIT = 16;
    localparam integer BIT_TIME_NS = CLKS_PER_BIT * 20;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg tx_start = 1'b0;
    reg [7:0] data_in = 8'h96;

    wire tx;
    wire tx_busy;
    wire tx_done;

    integer bit_num;
    integer done_count = 0;

    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) dut (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .data_in(data_in),
        .tx(tx),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    always #10 clk = ~clk;

    always @(posedge clk) begin
        if (tx_done)
            done_count = done_count + 1;
    end

    initial begin
        $dumpfile("/tmp/uart_tx.vcd");
        $dumpvars(0, tb_uart_tx);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        @(negedge clk);
        tx_start = 1'b1;
        @(negedge clk);
        tx_start = 1'b0;

        // Sampel di tengah start bit.
        #(BIT_TIME_NS / 2);
        if (tx !== 1'b0)
            $fatal(1, "Start bit seharusnya low");

        // Sampel di tengah tiap bit data, LSB lebih dahulu.
        for (bit_num = 0; bit_num < 8; bit_num = bit_num + 1) begin
            #(BIT_TIME_NS);
            if (tx !== data_in[bit_num])
                $fatal(1, "Bit data ke-%0d salah", bit_num);
        end

        // Stop bit harus high.
        #(BIT_TIME_NS);
        if (tx !== 1'b1)
            $fatal(1, "Stop bit seharusnya high");

        repeat (12) @(posedge clk);

        if (tx_busy !== 1'b0)
            $fatal(1, "tx_busy seharusnya nonaktif setelah transmisi");

        if (done_count != 1)
            $fatal(1, "Jumlah pulse tx_done salah: %0d", done_count);

        $display("PASS: uart_tx mengirim byte 0x%h", data_in);
        $finish;
    end

endmodule
