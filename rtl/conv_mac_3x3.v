module conv_mac_3x3 (
    input  wire        clk,
    input  wire        rst,
    input  wire        in_valid,
    input  wire [71:0] pixels_flat,
    input  wire [71:0] weights_flat,
    output reg         out_valid,
    output reg signed [31:0] result
);

    // Lane 0 berada pada bit [7:0], lane 1 pada [15:8], dan seterusnya.
    // Urutannya row-major: kiri ke kanan, lalu baris berikutnya.
    function signed [19:0] dot_product;
        input [71:0] pixels;
        input [71:0] weights;

        integer i;
        reg signed [15:0] pixel_value;
        reg signed [15:0] weight_value;
        reg signed [15:0] product;
        reg signed [19:0] total;

        begin
            total = 20'sd0;

            for (i = 0; i < 9; i = i + 1) begin
                // Piksel UINT8 diperlebar dengan nol.
                pixel_value = {8'b0, pixels[i*8 +: 8]};

                // Bobot INT8 diperlebar dengan mempertahankan sign bit.
                weight_value = {
                    {8{weights[i*8 + 7]}},
                    weights[i*8 +: 8]
                };

                product = pixel_value * weight_value;
                total = total + {{4{product[15]}}, product};
            end

            dot_product = total;
        end
    endfunction

    wire signed [19:0] sum;
    assign sum = dot_product(pixels_flat, weights_flat);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            result    <= 32'sd0;
            out_valid <= 1'b0;
        end else begin
            out_valid <= in_valid;

            if (in_valid) begin
                result <= {{12{sum[19]}}, sum};
            end
        end
    end

endmodule
