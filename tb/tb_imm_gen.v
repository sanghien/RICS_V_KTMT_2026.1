`timescale 1ns/1ps

module tb_imm_gen;
    // Tham so va tin hieu vao DUT
    localparam DATA_WIDTH = 32;

    reg [DATA_WIDTH-1:0] inst;
    reg [2:0]            imm_sel;

    // Tin hieu ra DUT
    wire [DATA_WIDTH-1:0] imm;

    // Ma chon dinh dang immediate (dong bo voi module imm_gen)
    localparam IMM_I = 3'b000;
    localparam IMM_S = 3'b001;
    localparam IMM_B = 3'b010;
    localparam IMM_U = 3'b011;
    localparam IMM_J = 3'b100;

    // Bien kiem thu
    integer error_count;

    // Buoc 1: Gan DUT vao testbench
    imm_gen #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .inst(inst),
        .imm_sel(imm_sel),
        .imm(imm)
    );

    // Task check_imm: ap dung ma lenh va so sanh immediate voi ky vong.
    task check_imm;
        input [1023:0]         test_name;
        input [DATA_WIDTH-1:0] in_inst;
        input [2:0]            in_sel;
        input [DATA_WIDTH-1:0] expected;
        begin
            inst    = in_inst;
            imm_sel = in_sel;
            #1;

            if (imm === expected) begin
                $display("[%0t] [PASS] %0s | imm = 0x%08h, expected = 0x%08h",
                         $time, test_name, imm, expected);
            end else begin
                $display("[%0t] [FAIL] %0s | imm = 0x%08h, expected = 0x%08h",
                         $time, test_name, imm, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu chinh
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        inst        = 32'd0;
        imm_sel     = IMM_I;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE imm_gen", $time);
        $display("========================================");

        // IG-01: I-type (lw x14, 8(x2); addi x15, x1, -50; +2047; -2048)
        check_imm("IG-01a IMM_I so duong (+8)",      32'h0081_2703, IMM_I, 32'h0000_0008);
        check_imm("IG-01b IMM_I so am (-50)",        32'hFCE0_8793, IMM_I, 32'hFFFF_FFCE);
        check_imm("IG-01c IMM_I bien +2047",         32'h7FF0_0093, IMM_I, 32'h0000_07FF);
        check_imm("IG-01d IMM_I bien -2048",         32'h8000_0093, IMM_I, 32'hFFFF_F800);

        // IG-02: S-type (sw x14, 8(x2); -16; +2047; -2048)
        check_imm("IG-02a IMM_S so duong (+8)",      32'h00E1_2423, IMM_S, 32'h0000_0008);
        check_imm("IG-02b IMM_S so am (-16)",        32'hFE00_2823, IMM_S, 32'hFFFF_FFF0);
        check_imm("IG-02c IMM_S bien +2047",         32'h7E00_2FA3, IMM_S, 32'h0000_07FF);
        check_imm("IG-02d IMM_S bien -2048",         32'h8000_2023, IMM_S, 32'hFFFF_F800);

        // IG-03: B-type (beq +16; beq -8; bit inst[7]=imm[11])
        check_imm("IG-03a IMM_B offset duong (+16)", 32'h00A9_8863, IMM_B, 32'h0000_0010);
        check_imm("IG-03b IMM_B offset am (-8)",    32'hFE01_8CE3, IMM_B, 32'hFFFF_FFF8);
        check_imm("IG-03c IMM_B bit inst[7] (+2048)",32'h0000_00E3, IMM_B, 32'h0000_0800);

        // IG-04: U-type (lui x10, 0x87654; lui x10, 0xDEADB)
        check_imm("IG-04a IMM_U 0x87654",            32'h8765_4537, IMM_U, 32'h8765_4000);
        check_imm("IG-04b IMM_U 0xDEADB",            32'hDEAD_B537, IMM_U, 32'hDEAD_B000);

        // IG-05: J-type (jal +20; jal -12; bit inst[20]=imm[11])
        check_imm("IG-05a IMM_J offset duong (+20)", 32'h0140_00EF, IMM_J, 32'h0000_0014);
        check_imm("IG-05b IMM_J offset am (-12)",   32'hFF5F_F0EF, IMM_J, 32'hFFFF_FFF4);
        check_imm("IG-05c IMM_J bit inst[20](+2048)",32'h0010_00EF, IMM_J, 32'h0000_0800);

        // IG-06: Ma du phong (Reserved) phai tra ve 0
        check_imm("IG-06a Reserved 3'b101",          32'hFFFF_FFFF, 3'b101, 32'h0000_0000);
        check_imm("IG-06b Reserved 3'b111",          32'hFFFF_FFFF, 3'b111, 32'h0000_0000);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST imm_gen DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST imm_gen THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
