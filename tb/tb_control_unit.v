`timescale 1ns/1ps

module tb_control_unit;
    // Tin hieu vao DUT
    reg [31:0] inst;
    reg        br_eq;
    reg        br_lt;

    // Tin hieu ra DUT
    wire       pc_sel;
    wire [2:0] imm_sel;
    wire       reg_wen;
    wire       br_un;
    wire       a_sel;
    wire       b_sel;
    wire [3:0] alu_sel;
    wire       mem_rw;
    wire [1:0] wb_sel;

    // Hang so kiem thu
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

    // Bien kiem thu
    integer error_count;

    // Buoc 1: Gan DUT vao testbench
    control_unit dut (
        .inst(inst),
        .br_eq(br_eq),
        .br_lt(br_lt),
        .pc_sel(pc_sel),
        .imm_sel(imm_sel),
        .reg_wen(reg_wen),
        .br_un(br_un),
        .a_sel(a_sel),
        .b_sel(b_sel),
        .alu_sel(alu_sel),
        .mem_rw(mem_rw),
        .wb_sel(wb_sel)
    );

    // Task check_ctrl: ap dung ma lenh va kiem tra toan bo 9 tin hieu dieu khien.
    task check_ctrl;
        input [1023:0] test_name;
        input [31:0]   in_inst;
        input          in_br_eq;
        input          in_br_lt;
        input          exp_pc_sel;
        input [2:0]    exp_imm_sel;
        input          exp_reg_wen;
        input          exp_br_un;
        input          exp_a_sel;
        input          exp_b_sel;
        input [3:0]    exp_alu_sel;
        input          exp_mem_rw;
        input [1:0]    exp_wb_sel;
        begin
            inst  = in_inst;
            br_eq = in_br_eq;
            br_lt = in_br_lt;
            #1;

            if ((pc_sel  === exp_pc_sel)  &&
                (imm_sel === exp_imm_sel) &&
                (reg_wen === exp_reg_wen) &&
                (br_un   === exp_br_un)   &&
                (a_sel   === exp_a_sel)   &&
                (b_sel   === exp_b_sel)   &&
                (alu_sel === exp_alu_sel) &&
                (mem_rw  === exp_mem_rw)  &&
                (wb_sel  === exp_wb_sel)) begin
                $display("[%0t] [PASS] %0s", $time, test_name);
            end else begin
                $display("[%0t] [FAIL] %0s | got: pc=%b imm=%b wen=%b brun=%b a=%b b=%b alu=%h mrw=%b wb=%b",
                         $time, test_name, pc_sel, imm_sel, reg_wen, br_un, a_sel, b_sel, alu_sel, mem_rw, wb_sel);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu chinh
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        inst        = 32'd0;
        br_eq       = 1'b0;
        br_lt       = 1'b0;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE control_unit", $time);
        $display("========================================");

        // CU-01: R-type (10 lenh) - {funct7, rs2, rs1, funct3, rd, 7'b0110011}
        check_ctrl("CU-01a R: add",  {7'b0000000, 10'd0, 3'b000, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_ADD,  0, WB_ALU);
        check_ctrl("CU-01b R: sub",  {7'b0100000, 10'd0, 3'b000, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_SUB,  0, WB_ALU);
        check_ctrl("CU-01c R: sll",  {7'b0000000, 10'd0, 3'b001, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_SLL,  0, WB_ALU);
        check_ctrl("CU-01d R: slt",  {7'b0000000, 10'd0, 3'b010, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_SLT,  0, WB_ALU);
        check_ctrl("CU-01e R: sltu", {7'b0000000, 10'd0, 3'b011, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_SLTU, 0, WB_ALU);
        check_ctrl("CU-01f R: xor",  {7'b0000000, 10'd0, 3'b100, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_XOR,  0, WB_ALU);
        check_ctrl("CU-01g R: srl",  {7'b0000000, 10'd0, 3'b101, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_SRL,  0, WB_ALU);
        check_ctrl("CU-01h R: sra",  {7'b0100000, 10'd0, 3'b101, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_SRA,  0, WB_ALU);
        check_ctrl("CU-01i R: or",   {7'b0000000, 10'd0, 3'b110, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_OR,   0, WB_ALU);
        check_ctrl("CU-01j R: and",  {7'b0000000, 10'd0, 3'b111, 5'd1, 7'b0110011}, 0, 0, 0, IMM_I, 1, 0, 0, 0, ALU_AND,  0, WB_ALU);

        // CU-02: I-arith (bao gom addi so am co inst[30]=1 van phai ra ALU_ADD)
        check_ctrl("CU-02a I: addi (+)",  {12'h005, 5'd0, 3'b000, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_ADD,  0, WB_ALU);
        check_ctrl("CU-02b I: addi (-)",  {12'hFCE, 5'd0, 3'b000, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_ADD,  0, WB_ALU);
        check_ctrl("CU-02c I: slti",      {12'h005, 5'd0, 3'b010, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_SLT,  0, WB_ALU);
        check_ctrl("CU-02d I: sltiu",     {12'h005, 5'd0, 3'b011, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_SLTU, 0, WB_ALU);
        check_ctrl("CU-02e I: xori",      {12'h005, 5'd0, 3'b100, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_XOR,  0, WB_ALU);
        check_ctrl("CU-02f I: ori",       {12'h005, 5'd0, 3'b110, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_OR,   0, WB_ALU);
        check_ctrl("CU-02g I: andi",      {12'h005, 5'd0, 3'b111, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_AND,  0, WB_ALU);
        check_ctrl("CU-02h I: slli",      {7'b0000000, 10'd2, 3'b001, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_SLL, 0, WB_ALU);
        check_ctrl("CU-02i I: srli",      {7'b0000000, 10'd2, 3'b101, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_SRL, 0, WB_ALU);
        check_ctrl("CU-02j I: srai",      {7'b0100000, 10'd2, 3'b101, 5'd1, 7'b0010011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_SRA, 0, WB_ALU);

        // CU-03: Load & Store
        check_ctrl("CU-03a Load: lw",     {12'h008, 5'd2, 3'b010, 5'd1, 7'b0000011}, 0, 0, 0, IMM_I, 1, 0, 0, 1, ALU_ADD,  0, WB_MEM);
        check_ctrl("CU-03b Store: sw",    {12'h008, 5'd2, 3'b010, 5'd0, 7'b0100011}, 0, 0, 0, IMM_S, 0, 0, 0, 1, ALU_ADD,  1, WB_ALU);

        // CU-04: Branch (6 lenh x 2 trang thai taken/not-taken)
        check_ctrl("CU-04a beq taken",     {17'd0, 3'b000, 5'd0, 7'b1100011}, 1, 0, 1, IMM_B, 0, 0, 1, 1, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-04b beq not-taken", {17'd0, 3'b000, 5'd0, 7'b1100011}, 0, 0, 0, IMM_B, 0, 0, 1, 1, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-04c bne taken",     {17'd0, 3'b001, 5'd0, 7'b1100011}, 0, 1, 1, IMM_B, 0, 0, 1, 1, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-04d bne not-taken", {17'd0, 3'b001, 5'd0, 7'b1100011}, 1, 0, 0, IMM_B, 0, 0, 1, 1, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-04e blt taken",     {17'd0, 3'b100, 5'd0, 7'b1100011}, 0, 1, 1, IMM_B, 0, 0, 1, 1, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-04f bge taken",     {17'd0, 3'b101, 5'd0, 7'b1100011}, 0, 0, 1, IMM_B, 0, 0, 1, 1, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-04g bltu taken",    {17'd0, 3'b110, 5'd0, 7'b1100011}, 0, 1, 1, IMM_B, 0, 1, 1, 1, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-04h bgeu taken",    {17'd0, 3'b111, 5'd0, 7'b1100011}, 0, 0, 1, IMM_B, 0, 1, 1, 1, ALU_ADD, 0, WB_ALU);

        // CU-05: Jump & Upper Immediate
        check_ctrl("CU-05a jal",   {20'h00010, 5'd1, 7'b1101111},        0, 0, 1, IMM_J, 1, 0, 1, 1, ALU_ADD,    0, WB_PC4);
        check_ctrl("CU-05b jalr",  {12'h000, 5'd1, 3'b000, 5'd1, 7'b1100111}, 0, 0, 1, IMM_I, 1, 0, 0, 1, ALU_ADD, 0, WB_PC4);
        check_ctrl("CU-05c lui",   {20'h12345, 5'd1, 7'b0110111},        0, 0, 0, IMM_U, 1, 0, 0, 1, ALU_PASS_B, 0, WB_ALU);
        check_ctrl("CU-05d auipc", {20'h12345, 5'd1, 7'b0010111},        0, 0, 0, IMM_U, 1, 0, 1, 1, ALU_ADD,    0, WB_ALU);

        // CU-06: Opcode khong hop le (ecall / 0) phai an toan (khong ghi reg/mem, pc_sel=0)
        check_ctrl("CU-06a ecall (bo qua an toan)", 32'h0000_0073, 1, 1, 0, IMM_I, 0, 0, 0, 0, ALU_ADD, 0, WB_ALU);
        check_ctrl("CU-06b opcode 0 (an toan)",     32'h0000_0000, 0, 0, 0, IMM_I, 0, 0, 0, 0, ALU_ADD, 0, WB_ALU);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST control_unit DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST control_unit THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
