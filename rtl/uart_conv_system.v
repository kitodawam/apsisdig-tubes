
module uart_conv_system #(
    parameter [15:0] CLKS_PER_BIT = 16'd434
) (
    input  wire clk,
    input  wire rst,
    input  wire uart_rx_pin,
    output wire uart_tx_pin,
output wire busy,
output wire frame_done,
output wire rx_error
);

wire result_rd_en;
wire result_rd_valid;

    wire [7:0] rx_data;
    wire rx_valid;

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
    wire [7:0] result_rd_addr;
    wire [31:0] result_rd_data;

    wire [7:0] tx_data;
    wire tx_start;
    wire tx_busy;
    wire tx_done;
    wire tx_complete;

    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_uart_rx (
        .clk(clk),
        .rst(rst),
        .rx(uart_rx_pin),
        .data_out(rx_data),
        .data_valid(rx_valid),
        .framing_error(rx_error)
    );

    conv_frame_controller u_controller (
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

    conv_top u_conv_core (
        .clk(clk),
        .rst(rst),
        .pixel_valid(pixel_valid),
        .pixel_in(pixel_in),
        .weights_flat(weights_flat),
        .result_valid(result_valid),
        .result(result_data),
        .frame_done(core_frame_done)
    );

    result_buffer u_result_buffer (
        .clk(clk),
        .wr_en(result_wr_en),
        .wr_addr(result_wr_addr),
        .wr_data(result_wr_data),
        .rd_addr(result_rd_addr),
        .rd_data(result_rd_data),
.rst(rst),
.rd_en(result_rd_en),
.rd_valid(result_rd_valid)
    );

    result_serializer u_serializer (
        .clk(clk),
        .rst(rst),
        .results_ready(results_ready),
        .result_rd_data(result_rd_data),
        .result_rd_addr(result_rd_addr),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .tx_data(tx_data),
        .tx_start(tx_start),
        .tx_complete(tx_complete),
.result_rd_valid(result_rd_valid),
.result_rd_en(result_rd_en)
    );

    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_uart_tx (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .data_in(tx_data),
        .tx(uart_tx_pin),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

endmodule
