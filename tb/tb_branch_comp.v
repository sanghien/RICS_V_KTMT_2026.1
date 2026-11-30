`timescale 1ns/1ps

module tb_branch_comp;
    // Tham so va tin hieu vao DUT
    localparam DATA_WIDTH = 32;

    reg [DATA_WIDTH-1:0] a;
    reg [DATA_WIDTH-1:0] b;
    reg                  br_un;

    // Tin hieu ra DUT
    wire br_eq;
    wire br_lt;

    // Bien kiem thu
    integer error_count;
    integer i;
    reg     exp_eq;
    reg     exp_lt;

    // Buoc 1: Gan DUT vao testbench
    branch_comp #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .a(a),
        .b(b),
        .br_un(br_un),
        .br_eq(br_eq),
        .br_lt(br_lt)
    );

    // Task check_br: ap dung input va so sanh co br_eq, br_lt voi ky vong.
    task check_br;
        input [1023:0]         test_name;
        input [DATA_WIDTH-1:0] in_a;
        input [DATA_WIDTH-1:0] in_b;
        input                  in_br_un;
        input                  expected_eq;
        input                  expected_lt;
        begin
            a     = in_a;
            b     = in_b;
            br_un = in_br_un;
            #1;

            if ((br_eq === expected_eq) && (br_lt === expected_lt)) begin
                $display("[%0t] [PASS] %0s | eq=%0b lt=%0b",
                         $time, test_name, br_eq, br_lt);
            end else begin
                $display("[%0t] [FAIL] %0s | eq=%0b(exp %0b) lt=%0b(exp %0b)",
                         $time, test_name, br_eq, expected_eq, br_lt, expected_lt);
                error_count = error_count + 1;
            end
        end
    endtask

    // Task check_br_quiet: dung cho vong lap random, chi in khi FAIL.
    task check_br_quiet;
        input [DATA_WIDTH-1:0] in_a;
        input [DATA_WIDTH-1:0] in_b;
        input                  in_br_un;
        input                  expected_eq;
        input                  expected_lt;
        begin
            a     = in_a;
            b     = in_b;
            br_un = in_br_un;
            #1;

            if ((br_eq !== expected_eq) || (br_lt !== expected_lt)) begin
                $display("[%0t] [FAIL] RANDOM br_un=%0b a=0x%08h b=0x%08h | eq=%0b(exp %0b) lt=%0b(exp %0b)",
                         $time, in_br_un, in_a, in_b, br_eq, expected_eq, br_lt, expected_lt);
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
        br_un       = 1'b0;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE branch_comp", $time);
        $display("========================================");

        // BC-01: So sanh bang nhau (br_eq)
        check_br("BC-01a 0 == 0 (signed)",             32'd0,         32'd0,         1'b0, 1'b1, 1'b0);
        check_br("BC-01b 0 == 0 (unsigned)",           32'd0,         32'd0,         1'b1, 1'b1, 1'b0);
        check_br("BC-01c -1 == -1 (signed)",           32'hFFFF_FFFF, 32'hFFFF_FFFF, 1'b0, 1'b1, 1'b0);
        check_br("BC-01d 100 != 200",                  32'd100,       32'd200,       1'b0, 1'b0, 1'b1);

        // BC-02: So sanh co dau (br_un = 0)
        check_br("BC-02a Signed 10 < 20",              32'd10,        32'd20,        1'b0, 1'b0, 1'b1);
        check_br("BC-02b Signed -1 < 1",               32'hFFFF_FFFF, 32'd1,         1'b0, 1'b0, 1'b1);
        check_br("BC-02c Signed -10 < -2",             32'hFFFF_FFF6, 32'hFFFF_FFFE, 1'b0, 1'b0, 1'b1);
        check_br("BC-02d Signed INT_MIN < INT_MAX",    32'h8000_0000, 32'h7FFF_FFFF, 1'b0, 1'b0, 1'b1);
        check_br("BC-02e Signed 50 > -5",              32'd50,        32'hFFFF_FFFB, 1'b0, 1'b0, 1'b0);

        // BC-03: So sanh khong dau (br_un = 1)
        check_br("BC-03a Unsigned 0 < 1",              32'd0,         32'd1,         1'b1, 1'b0, 1'b1);
        check_br("BC-03b Unsigned 0xFFFF_FFFF > 1",    32'hFFFF_FFFF, 32'd1,         1'b1, 1'b0, 1'b0);
        check_br("BC-03c Unsigned 0x8000_0000 > MAX",  32'h8000_0000, 32'h7FFF_FFFF, 1'b1, 1'b0, 1'b0);
        check_br("BC-03d Unsigned 10 < 20",            32'd10,        32'd20,        1'b1, 1'b0, 1'b1);

        // BC-04: Kiem thu ngau nhien 500 vector cho ca signed va unsigned
        for (i = 0; i < 500; i = i + 1) begin
            a      = $random;
            b      = $random;
            br_un  = {$random} % 2;
            exp_eq = (a == b);
            exp_lt = br_un ? (a < b) : ($signed(a) < $signed(b));
            check_br_quiet(a, b, br_un, exp_eq, exp_lt);
        end
        $display("[%0t] [INFO] Da chay xong 500 vector ngau nhien", $time);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST branch_comp DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST branch_comp THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
