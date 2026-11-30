module imm_gen #(
    parameter DATA_WIDTH = 32
) (
    // Nhom dau vao ma lenh va loai immediate
    input  wire [DATA_WIDTH-1:0] inst,
    input  wire [2:0]            imm_sel,

    // Nhom dau ra gia tri immediate 32-bit
    output reg  [DATA_WIDTH-1:0] imm
);

    // Buoc 1: Dinh nghia ma chon dinh dang immediate (khop voi spec_imm_gen.md).
    localparam IMM_I = 3'b000;
    localparam IMM_S = 3'b001;
    localparam IMM_B = 3'b010;
    localparam IMM_U = 3'b011;
    localparam IMM_J = 3'b100;

    // Buoc 2: Trich xuat bit va mo rong dau theo tung dinh dang lenh RV32I.
    always @(*) begin
        case (imm_sel)
            IMM_I:   imm = {{21{inst[31]}}, inst[30:20]};
            IMM_S:   imm = {{21{inst[31]}}, inst[30:25], inst[11:7]};
            IMM_B:   imm = {{20{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0};
            IMM_U:   imm = {inst[31:12], 12'b0};
            IMM_J:   imm = {{12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0};
            default: imm = {DATA_WIDTH{1'b0}};
        endcase
    end

endmodule
