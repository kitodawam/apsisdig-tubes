module result_buffer (
    input  wire        clk,
    input  wire        rst,

    input  wire        wr_en,
    input  wire [7:0]  wr_addr,
    input  wire [31:0] wr_data,

    input  wire        rd_en,
    input  wire [7:0]  rd_addr,
    output reg  [31:0] rd_data,
    output reg         rd_valid
);

    reg [31:0] mem [0:195];

    // 196 word dibagi menjadi 13 bank.
    // Bank 0-11 memuat 16 word; bank 12 memuat alamat 192-195.
    reg [31:0] bank_word_q [0:12];
    reg [3:0] bank_sel_q;
    reg       rd_valid_q;

    // Tulis satu hasil per siklus.
    always @(posedge clk) begin
        if (wr_en && (wr_addr < 8'd196))
            mem[wr_addr] <= wr_data;
    end

    // Baca satu word dari masing-masing bank berdasarkan offset alamat.
    genvar bank;
    generate
        for (bank = 0; bank < 12; bank = bank + 1) begin : GEN_READ_BANK
            always @(posedge clk) begin
                if (rd_en)
                    bank_word_q[bank] <=
                        mem[(bank * 16) + rd_addr[3:0]];
            end
        end
    endgenerate

    // Bank terakhir hanya memiliki empat alamat valid: 192 sampai 195.
    always @(posedge clk) begin
        if (rd_en) begin
            case (rd_addr[3:0])
                4'd0: bank_word_q[12] <= mem[192];
                4'd1: bank_word_q[12] <= mem[193];
                4'd2: bank_word_q[12] <= mem[194];
                4'd3: bank_word_q[12] <= mem[195];
                default: bank_word_q[12] <= 32'd0;
            endcase
        end
    end

    // Pilih output bank dan keluarkan data/valid dengan latensi dua siklus.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bank_sel_q <= 4'd0;
            rd_valid_q <= 1'b0;
            rd_valid   <= 1'b0;
            rd_data    <= 32'd0;
        end else begin
            rd_valid_q <= rd_en;
            rd_valid   <= rd_valid_q;

            if (rd_en)
                bank_sel_q <= rd_addr[7:4];

            if (rd_valid_q) begin
                if (bank_sel_q < 4'd13)
                    rd_data <= bank_word_q[bank_sel_q];
                else
                    rd_data <= 32'd0;
            end
        end
    end

endmodule
