module reg_file #(
    parameter DATA_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5
) (
    // Nhom tin hieu dong ho va reset
    input  wire                      clk,
    input  wire                      rst_n,

    // Nhom dieu khien va dia chi
    input  wire                      reg_wen,
    input  wire [REG_ADDR_WIDTH-1:0] addr_a,
    input  wire [REG_ADDR_WIDTH-1:0] addr_b,
    input  wire [REG_ADDR_WIDTH-1:0] addr_d,

    // Nhom du lieu vao/ra
    input  wire [DATA_WIDTH-1:0]     data_d,
    output wire [DATA_WIDTH-1:0]     data_a,
    output wire [DATA_WIDTH-1:0]     data_b
);

    // Buoc 1: Khai bao mang 32 thanh ghi 32-bit.
    localparam NUM_REGS = (1 << REG_ADDR_WIDTH);
    reg [DATA_WIDTH-1:0] regs [0:NUM_REGS-1];
    integer i;

    // Buoc 2: Doc du lieu bat dong bo (combinational), x0 luon bang 0.
    assign data_a = (addr_a == {REG_ADDR_WIDTH{1'b0}}) ? {DATA_WIDTH{1'b0}} : regs[addr_a];
    assign data_b = (addr_b == {REG_ADDR_WIDTH{1'b0}}) ? {DATA_WIDTH{1'b0}} : regs[addr_b];

    // Buoc 3: Ghi du lieu tai canh len clock va reset bat dong bo muc thap.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < NUM_REGS; i = i + 1) begin
                regs[i] <= {DATA_WIDTH{1'b0}};
            end
        end else if (reg_wen && (addr_d != {REG_ADDR_WIDTH{1'b0}})) begin
            regs[addr_d] <= data_d;
        end
    end

endmodule
