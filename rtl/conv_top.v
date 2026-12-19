
module conv_top (
    input  wire        clk,
    input  wire        rst,
    input  wire        pixel_valid,
    input  wire [7:0]  pixel_in,
    input  wire [71:0] weights_flat,
    output wire        result_valid,
    output wire signed [31:0] result,
    output wire        frame_done
);

    wire window_valid;
    wire [71:0] window_flat;

    line_buffer_3x3 u_line_buffer (
        .clk(clk),
        .rst(rst),
        .pixel_valid(pixel_valid),
        .pixel_in(pixel_in),
        .window_valid(window_valid),
        .window_flat(window_flat),
        .frame_done(frame_done)
    );

    conv_mac_3x3 u_mac (
        .clk(clk),
        .rst(rst),
        .in_valid(window_valid),
        .pixels_flat(window_flat),
        .weights_flat(weights_flat),
        .out_valid(result_valid),
        .result(result)
    );

endmodule
