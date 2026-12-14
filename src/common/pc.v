module pc #(
    parameter ADDR_WIDTH = 32,
    parameter PC_RESET   = 32'h0000_0000
) (
    // Nhom tin hieu dong ho va reset
    input  wire                  clk,
    input  wire                  rst_n,

    // Nhom dia chi vao/ra
    input  wire [ADDR_WIDTH-1:0] next_pc,
    output reg  [ADDR_WIDTH-1:0] pc
);

    // Buoc 1: Cap nhat pc tai canh len clock va reset bat dong bo muc thap.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= PC_RESET;
        end else begin
            pc <= next_pc;
        end
    end

endmodule
