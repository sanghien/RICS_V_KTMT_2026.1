`timescale 1ns/1ps

module tb_alu;
    // Tham so va tin hieu vao DUT
    localparam DATA_WIDTH = 32;

    reg [DATA_WIDTH-1:0] a;
    reg [DATA_WIDTH-1:0] b;
    reg [3:0]            alu_sel;

    // Tin hieu ra DUT
    wire [DATA_WIDTH-1:0] result;

    // Ma phep toan ALU (dong bo voi module alu)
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

    // Bien kiem thu
    integer error_count;
    integer i;
    reg [DATA_WIDTH-1:0] exp_rand;

    // Buoc 1: Gan DUT vao testbench
    alu #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .a(a),
        .b(b),
        .alu_sel(alu_sel),
        .result(result)
    );

    // Task check_alu: ap dung input va so sanh ket qua thuc te voi ky vong.
    task check_alu;
        input [1023:0]         test_name;
        input [DATA_WIDTH-1:0] in_a;
        input [DATA_WIDTH-1:0] in_b;
        input [3:0]            in_sel;
        input [DATA_WIDTH-1:0] expected;
        begin
            a       = in_a;
            b       = in_b;
            alu_sel = in_sel;
            #1;

            if (result === expected) begin
                $display("[%0t] [PASS] %0s | result = 0x%08h, expected = 0x%08h",
                         $time, test_name, result, expected);
            end else begin
                $display("[%0t] [FAIL] %0s | result = 0x%08h, expected = 0x%08h",
                         $time, test_name, result, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Task check_alu_quiet: dung cho vong lap random, chi in khi FAIL.
    task check_alu_quiet;
        input [DATA_WIDTH-1:0] in_a;
        input [DATA_WIDTH-1:0] in_b;
        input [3:0]            in_sel;
        input [DATA_WIDTH-1:0] expected;
        begin
            a       = in_a;
            b       = in_b;
            alu_sel = in_sel;
            #1;

            if (result !== expected) begin
                $display("[%0t] [FAIL] RANDOM sel=%0h a=0x%08h b=0x%08h | result = 0x%08h, expected = 0x%08h",
                         $time, in_sel, in_a, in_b, result, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu chinh
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        a           = 32'd0;
        b           = 32'd0;
        alu_sel     = ALU_ADD;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE alu", $time);
        $display("========================================");

        // ALU-01: Phep cong (ADD) va tran so
        check_alu("ALU-01a ADD co ban",       32'd15,        32'd27,        ALU_ADD, 32'd42);
        check_alu("ALU-01b ADD am + duong",   32'hFFFF_FFFB, 32'd10,        ALU_ADD, 32'd5);
        check_alu("ALU-01c ADD tran so",      32'hFFFF_FFFF, 32'd1,         ALU_ADD, 32'h0000_0000);

        // ALU-02: Phep tru (SUB) va underflow
        check_alu("ALU-02a SUB co ban",       32'd50,        32'd18,        ALU_SUB, 32'd32);
        check_alu("ALU-02b SUB bang nhau",    32'd123,       32'd123,       ALU_SUB, 32'd0);
        check_alu("ALU-02c SUB underflow",    32'd0,         32'd1,         ALU_SUB, 32'hFFFF_FFFF);

        // ALU-03: Dich trai logic (SLL)
        check_alu("ALU-03a SLL 0 bit",        32'h1234_5678, 32'd0,         ALU_SLL, 32'h1234_5678);
        check_alu("ALU-03b SLL 4 bit",        32'h0000_000F, 32'd4,         ALU_SLL, 32'h0000_00F0);
        check_alu("ALU-03c SLL 31 bit",       32'h0000_0001, 32'd31,        ALU_SLL, 32'h8000_0000);
        check_alu("ALU-03d SLL b>=32 (33)",   32'h0000_0005, 32'd33,        ALU_SLL, 32'h0000_000A);

        // ALU-04: So sanh co dau (SLT)
        check_alu("ALU-04a SLT am < duong",   32'hFFFF_FFFF, 32'd1,         ALU_SLT, 32'd1);
        check_alu("ALU-04b SLT am < am",      32'hFFFF_FFFB, 32'hFFFF_FFFF, ALU_SLT, 32'd1);
        check_alu("ALU-04c SLT bang nhau",    32'd10,        32'd10,        ALU_SLT, 32'd0);
        check_alu("ALU-04d SLT INT_MIN<MAX",  32'h8000_0000, 32'h7FFF_FFFF, ALU_SLT, 32'd1);

        // ALU-05: So sanh khong dau (SLTU)
        check_alu("ALU-05a SLTU 0 < 1",       32'd0,         32'd1,         ALU_SLTU, 32'd1);
        check_alu("ALU-05b SLTU MAX > 1",     32'hFFFF_FFFF, 32'd1,         ALU_SLTU, 32'd0);
        check_alu("ALU-05c SLTU bang nhau",   32'h8000_0000, 32'h8000_0000, ALU_SLTU, 32'd0);

        // ALU-06: Phep XOR
        check_alu("ALU-06a XOR voi chinh no", 32'hA5A5_5A5A, 32'hA5A5_5A5A, ALU_XOR, 32'h0000_0000);
        check_alu("ALU-06b XOR dao bit",      32'h1234_5678, 32'hFFFF_FFFF, ALU_XOR, 32'hEDCB_A987);

        // ALU-07: Dich phai logic (SRL)
        check_alu("ALU-07a SRL so am bit31",  32'h8000_0000, 32'd4,         ALU_SRL, 32'h0800_0000);
        check_alu("ALU-07b SRL b>=32 (36)",   32'h8000_0000, 32'd36,        ALU_SRL, 32'h0800_0000);

        // ALU-08: Dich phai so hoc (SRA)
        check_alu("ALU-08a SRA so am",        32'h8000_0000, 32'd4,         ALU_SRA, 32'hF800_0000);
        check_alu("ALU-08b SRA so duong",     32'h7000_0000, 32'd4,         ALU_SRA, 32'h0700_0000);

        // ALU-09: Phep OR
        check_alu("ALU-09a OR bitmask",       32'h0F0F_0000, 32'h0000_F0F0, ALU_OR,  32'h0F0F_F0F0);

        // ALU-10: Phep AND
        check_alu("ALU-10a AND bitmask",      32'h1234_5678, 32'h0000_00FF, ALU_AND, 32'h0000_0078);

        // ALU-11: Truyen thang B (PASS_B cho LUI)
        check_alu("ALU-11a PASS_B",           32'hDEAD_BEEF, 32'h1234_5000, ALU_PASS_B, 32'h1234_5000);

        // ALU-12: Ma du phong (Reserved) phai tra ve 0
        check_alu("ALU-12a Reserved 4'hB",    32'h1111_2222, 32'h3333_4444, 4'hB, 32'h0000_0000);
        check_alu("ALU-12b Reserved 4'hF",    32'hFFFF_FFFF, 32'hFFFF_FFFF, 4'hF, 32'h0000_0000);

        // ALU-13: Kiem thu ngau nhien 1000 vector
        for (i = 0; i < 1000; i = i + 1) begin
            a       = $random;
            b       = $random;
            alu_sel = {$random} % 11;
            case (alu_sel)
                ALU_ADD:    exp_rand = a + b;
                ALU_SUB:    exp_rand = a - b;
                ALU_SLL:    exp_rand = a << b[4:0];
                ALU_SLT:    exp_rand = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
                ALU_SLTU:   exp_rand = (a < b) ? 32'd1 : 32'd0;
                ALU_XOR:    exp_rand = a ^ b;
                ALU_SRL:    exp_rand = a >> b[4:0];
                ALU_SRA:    exp_rand = $signed(a) >>> b[4:0];
                ALU_OR:     exp_rand = a | b;
                ALU_AND:    exp_rand = a & b;
                ALU_PASS_B: exp_rand = b;
                default:    exp_rand = 32'd0;
            endcase
            check_alu_quiet(a, b, alu_sel, exp_rand);
        end
        $display("[%0t] [INFO] Da chay xong 1000 vector ngau nhien", $time);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST alu DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST alu THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
