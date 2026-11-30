module control_unit (
    // Nhom dau vao ma lenh va co so sanh nhanh
    input  wire [31:0] inst,
    input  wire        br_eq,
    input  wire        br_lt,

    // Nhom tin hieu dieu khien datapath dau ra
    output reg         pc_sel,
    output reg  [2:0]  imm_sel,
    output reg         reg_wen,
    output reg         br_un,
    output reg         a_sel,
    output reg         b_sel,
    output reg  [3:0]  alu_sel,
    output reg         mem_rw,
    output reg  [1:0]  wb_sel
);

    // Buoc 1: Tach cac truong opcode, funct3, funct7[5] tu ma lenh 32-bit.
    wire [6:0] opcode   = inst[6:0];
    wire [2:0] funct3   = inst[14:12];
    wire       funct7_5 = inst[30];

    // Buoc 2: Dinh nghia cac hang so opcode, imm_sel, alu_sel, wb_sel.
    localparam OP_R_TYPE  = 7'b0110011;
    localparam OP_I_ARITH = 7'b0010011;
    localparam OP_LOAD    = 7'b0000011;
    localparam OP_STORE   = 7'b0100011;
    localparam OP_BRANCH  = 7'b1100011;
    localparam OP_JAL     = 7'b1101111;
    localparam OP_JALR    = 7'b1100111;
    localparam OP_LUI     = 7'b0110111;
    localparam OP_AUIPC   = 7'b0010111;

    localparam IMM_I = 3'b000;
    localparam IMM_S = 3'b001;
    localparam IMM_B = 3'b010;
    localparam IMM_U = 3'b011;
    localparam IMM_J = 3'b100;

    localparam ALU_ADD    = 4'b0000;
    localparam ALU_SUB    = 4'b0001;
    localparam ALU_SLL    = 4'b0010;
    localparam ALU_SLT    = 4'b0011;
    localparam ALU_SLTU   = 4'b0100;
    localparam ALU_XOR    = 4'b0101;
    localparam ALU_SRL    = 4'b0110;
    localparam ALU_SRA    = 4'b0111;
    localparam ALU_OR     = 4'b1000;
    localparam ALU_AND    = 4'b1001;
    localparam ALU_PASS_B = 4'b1010;

    localparam WB_MEM = 2'b00;
    localparam WB_ALU = 2'b01;
    localparam WB_PC4 = 2'b10;

    // Buoc 3: Giai ma to hop cac tin hieu dieu khien theo opcode/funct3/funct7.
    always @(*) begin
        // Gia tri mac dinh an toan tranh infer latch va ghi sai trang thai
        pc_sel  = 1'b0;
        imm_sel = IMM_I;
        reg_wen = 1'b0;
        br_un   = 1'b0;
        a_sel   = 1'b0;
        b_sel   = 1'b0;
        alu_sel = ALU_ADD;
        mem_rw  = 1'b0;
        wb_sel  = WB_ALU;

        case (opcode)
            OP_R_TYPE: begin
                reg_wen = 1'b1;
                a_sel   = 1'b0;
                b_sel   = 1'b0;
                wb_sel  = WB_ALU;
                case (funct3)
                    3'b000:  alu_sel = funct7_5 ? ALU_SUB : ALU_ADD;
                    3'b001:  alu_sel = ALU_SLL;
                    3'b010:  alu_sel = ALU_SLT;
                    3'b011:  alu_sel = ALU_SLTU;
                    3'b100:  alu_sel = ALU_XOR;
                    3'b101:  alu_sel = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110:  alu_sel = ALU_OR;
                    3'b111:  alu_sel = ALU_AND;
                    default: alu_sel = ALU_ADD;
                endcase
            end

            OP_I_ARITH: begin
                imm_sel = IMM_I;
                reg_wen = 1'b1;
                a_sel   = 1'b0;
                b_sel   = 1'b1;
                wb_sel  = WB_ALU;
                case (funct3)
                    3'b000:  alu_sel = ALU_ADD; // Luon cong, bo qua inst[30]
                    3'b001:  alu_sel = ALU_SLL;
                    3'b010:  alu_sel = ALU_SLT;
                    3'b011:  alu_sel = ALU_SLTU;
                    3'b100:  alu_sel = ALU_XOR;
                    3'b101:  alu_sel = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110:  alu_sel = ALU_OR;
                    3'b111:  alu_sel = ALU_AND;
                    default: alu_sel = ALU_ADD;
                endcase
            end

            OP_LOAD: begin
                imm_sel = IMM_I;
                reg_wen = 1'b1;
                a_sel   = 1'b0;
                b_sel   = 1'b1;
                alu_sel = ALU_ADD;
                mem_rw  = 1'b0;
                wb_sel  = WB_MEM;
            end

            OP_STORE: begin
                imm_sel = IMM_S;
                reg_wen = 1'b0;
                a_sel   = 1'b0;
                b_sel   = 1'b1;
                alu_sel = ALU_ADD;
                mem_rw  = 1'b1;
            end

            OP_BRANCH: begin
                imm_sel = IMM_B;
                reg_wen = 1'b0;
                br_un   = funct3[1]; // 1 cho bltu (110) va bgeu (111)
                a_sel   = 1'b1;      // PC
                b_sel   = 1'b1;      // Imm
                alu_sel = ALU_ADD;
                case (funct3)
                    3'b000:  pc_sel = br_eq;  // beq
                    3'b001:  pc_sel = ~br_eq; // bne
                    3'b100:  pc_sel = br_lt;  // blt
                    3'b101:  pc_sel = ~br_lt; // bge
                    3'b110:  pc_sel = br_lt;  // bltu
                    3'b111:  pc_sel = ~br_lt; // bgeu
                    default: pc_sel = 1'b0;
                endcase
            end

            OP_JAL: begin
                pc_sel  = 1'b1;
                imm_sel = IMM_J;
                reg_wen = 1'b1;
                a_sel   = 1'b1; // PC
                b_sel   = 1'b1; // Imm
                alu_sel = ALU_ADD;
                wb_sel  = WB_PC4;
            end

            OP_JALR: begin
                pc_sel  = 1'b1;
                imm_sel = IMM_I;
                reg_wen = 1'b1;
                a_sel   = 1'b0; // rs1
                b_sel   = 1'b1; // Imm
                alu_sel = ALU_ADD;
                wb_sel  = WB_PC4;
            end

            OP_LUI: begin
                imm_sel = IMM_U;
                reg_wen = 1'b1;
                a_sel   = 1'b0;
                b_sel   = 1'b1;
                alu_sel = ALU_PASS_B;
                wb_sel  = WB_ALU;
            end

            OP_AUIPC: begin
                imm_sel = IMM_U;
                reg_wen = 1'b1;
                a_sel   = 1'b1; // PC
                b_sel   = 1'b1; // Imm
                alu_sel = ALU_ADD;
                wb_sel  = WB_ALU;
            end

            default: begin
                // Giu nguyen gia tri mac dinh an toan
            end
        endcase
    end

endmodule
