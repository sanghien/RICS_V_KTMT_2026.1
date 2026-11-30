module riscv_top #(
    parameter ADDR_WIDTH     = 32,
    parameter DATA_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5,
    parameter IMEM_DEPTH     = 1024,
    parameter DMEM_DEPTH     = 1024,
    parameter PC_RESET       = 32'h0000_0000,
    parameter IMEM_INIT_FILE = ""
) (
    // Nhom tin hieu dong ho va reset
    input  wire                  clk,
    input  wire                  rst_n,

    // Nhom tin hieu quan sat (debug / mo phong)
    output wire [ADDR_WIDTH-1:0] debug_pc,
    output wire [DATA_WIDTH-1:0] debug_inst,
    output wire [DATA_WIDTH-1:0] debug_alu_result
);

    // Buoc 1: Khai bao cac day noi datapath va tin hieu dieu khien.
    wire [ADDR_WIDTH-1:0] pc;
    wire [ADDR_WIDTH-1:0] pc_plus_4;
    wire [ADDR_WIDTH-1:0] next_pc;
    wire [DATA_WIDTH-1:0] inst;
    wire [DATA_WIDTH-1:0] imm;
    wire [DATA_WIDTH-1:0] rs1_data;
    wire [DATA_WIDTH-1:0] rs2_data;
    wire [DATA_WIDTH-1:0] wb_data;
    wire [DATA_WIDTH-1:0] alu_in_a;
    wire [DATA_WIDTH-1:0] alu_in_b;
    wire [DATA_WIDTH-1:0] alu_result;
    wire [DATA_WIDTH-1:0] mem_read_data;

    wire       br_eq;
    wire       br_lt;
    wire       pc_sel;
    wire [2:0] imm_sel;
    wire       reg_wen;
    wire       br_un;
    wire       a_sel;
    wire       b_sel;
    wire [3:0] alu_sel;
    wire       mem_rw;
    wire [1:0] wb_sel;

    localparam WB_MEM = 2'b00;
    localparam WB_ALU = 2'b01;
    localparam WB_PC4 = 2'b10;

    // Buoc 2: Tang IF - Program Counter, bo cong +4, Mux PCSel va Instruction Memory.
    assign pc_plus_4 = pc + 32'd4;
    assign next_pc   = pc_sel ? {alu_result[ADDR_WIDTH-1:1], 1'b0} : pc_plus_4;

    pc #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .PC_RESET(PC_RESET)
    ) u_pc (
        .clk(clk),
        .rst_n(rst_n),
        .next_pc(next_pc),
        .pc(pc)
    );

    inst_mem #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .IMEM_DEPTH(IMEM_DEPTH),
        .INIT_FILE(IMEM_INIT_FILE)
    ) u_inst_mem (
        .addr(pc),
        .inst(inst)
    );

    // Buoc 3: Tang ID - Control Unit, Register File, Immediate Generator va Branch Comparator.
    control_unit u_control_unit (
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

    reg_file #(
        .DATA_WIDTH(DATA_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) u_reg_file (
        .clk(clk),
        .rst_n(rst_n),
        .reg_wen(reg_wen),
        .addr_a(inst[19:15]),
        .addr_b(inst[24:20]),
        .addr_d(inst[11:7]),
        .data_d(wb_data),
        .data_a(rs1_data),
        .data_b(rs2_data)
    );

    imm_gen #(
        .DATA_WIDTH(DATA_WIDTH)
    ) u_imm_gen (
        .inst(inst),
        .imm_sel(imm_sel),
        .imm(imm)
    );

    branch_comp #(
        .DATA_WIDTH(DATA_WIDTH)
    ) u_branch_comp (
        .a(rs1_data),
        .b(rs2_data),
        .br_un(br_un),
        .br_eq(br_eq),
        .br_lt(br_lt)
    );

    // Buoc 4: Tang EX - Mux ASel, Mux BSel va ALU.
    assign alu_in_a = a_sel ? pc  : rs1_data;
    assign alu_in_b = b_sel ? imm : rs2_data;

    alu #(
        .DATA_WIDTH(DATA_WIDTH)
    ) u_alu (
        .a(alu_in_a),
        .b(alu_in_b),
        .alu_sel(alu_sel),
        .result(alu_result)
    );

    // Buoc 5: Tang MEM - Data Memory.
    data_mem #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .DMEM_DEPTH(DMEM_DEPTH)
    ) u_data_mem (
        .clk(clk),
        .rst_n(rst_n),
        .mem_rw(mem_rw),
        .funct3(inst[14:12]),
        .addr(alu_result),
        .data_w(rs2_data),
        .data_r(mem_read_data)
    );

    // Buoc 6: Tang WB - Mux WBSel chon du lieu ghi nguoc ve Register File.
    assign wb_data = (wb_sel == WB_MEM) ? mem_read_data :
                     (wb_sel == WB_PC4) ? pc_plus_4     :
                                          alu_result;

    // Buoc 7: Noi tin hieu quan sat ra ngoai.
    assign debug_pc         = pc;
    assign debug_inst       = inst;
    assign debug_alu_result = alu_result;

endmodule
