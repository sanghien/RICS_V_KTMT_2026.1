`timescale 1ns/1ps

module tb_pc;
    // Tham so va tin hieu vao DUT
    localparam ADDR_WIDTH = 32;
    localparam PC_RESET   = 32'h0000_0000;

    reg                   clk;
    reg                   rst_n;
    reg  [ADDR_WIDTH-1:0] next_pc;

    // Tin hieu ra DUT
    wire [ADDR_WIDTH-1:0] pc;

    // Bien kiem thu
    integer error_count;
    integer idx;

    // Buoc 1: Gan DUT vao testbench
    pc #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .PC_RESET(PC_RESET)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .next_pc(next_pc),
        .pc(pc)
    );

    // Tao xung clock chu ky 10 ns
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Task check_pc: so sanh gia tri pc hien tai voi gia tri ky vong.
    task check_pc;
        input [1023:0]         test_name;
        input [ADDR_WIDTH-1:0] expected;
        begin
            if (pc === expected) begin
                $display("[%0t] [PASS] %0s | pc = 0x%08h, expected = 0x%08h",
                         $time, test_name, pc, expected);
            end else begin
                $display("[%0t] [FAIL] %0s | pc = 0x%08h, expected = 0x%08h",
                         $time, test_name, pc, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu chinh
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        rst_n       = 1'b0;
        next_pc     = 32'h0000_0004;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE pc", $time);
        $display("========================================");

        // PC-01: Reset bat dong bo ban dau (khong can doi posedge clk)
        #1;
        check_pc("PC-01 Reset bat dong bo ban dau", PC_RESET);

        // PC-02: Tang tuan tu PC + 4 qua 5 chu ky
        @(negedge clk);
        rst_n = 1'b1;
        for (idx = 1; idx <= 5; idx = idx + 1) begin
            next_pc = pc + 32'd4;
            @(posedge clk);
            #1;
            check_pc("PC-02 Tang tuan tu PC+4", idx * 4);
        end

        // PC-03: On dinh giua chu ky (doi next_pc tai negedge, pc chua duoc doi truoc posedge)
        @(negedge clk);
        next_pc = 32'h0000_0088;
        #1;
        check_pc("PC-03 Giu nguyen pc truoc posedge clk", 32'h0000_0014);

        // PC-04: Nhay dia chi (Branch / Jump target)
        @(posedge clk);
        #1;
        check_pc("PC-04a Chot dia chi 0x0000_0088", 32'h0000_0088);

        @(negedge clk);
        next_pc = 32'h0000_1000;
        @(posedge clk);
        #1;
        check_pc("PC-04b Nhay tien 0x0000_1000", 32'h0000_1000);

        @(negedge clk);
        next_pc = 32'h0000_0020;
        @(posedge clk);
        #1;
        check_pc("PC-04c Nhay lui 0x0000_0020", 32'h0000_0020);

        // PC-05: Reset bat dong bo giua chung (khong can doi posedge clk)
        @(negedge clk);
        rst_n = 1'b0;
        #1;
        check_pc("PC-05 Reset bat dong bo giua chung", PC_RESET);
        rst_n = 1'b1;

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST pc DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST pc THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
