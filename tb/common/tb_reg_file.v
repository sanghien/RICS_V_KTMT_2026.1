`timescale 1ns/1ps

module tb_reg_file;
    // Tham so va tin hieu vao DUT
    localparam DATA_WIDTH     = 32;
    localparam REG_ADDR_WIDTH = 5;
    localparam NUM_REGS       = (1 << REG_ADDR_WIDTH);

    reg                      clk;
    reg                      rst_n;
    reg                      reg_wen;
    reg [REG_ADDR_WIDTH-1:0] addr_a;
    reg [REG_ADDR_WIDTH-1:0] addr_b;
    reg [REG_ADDR_WIDTH-1:0] addr_d;
    reg [DATA_WIDTH-1:0]     data_d;

    // Tin hieu ra DUT
    wire [DATA_WIDTH-1:0] data_a;
    wire [DATA_WIDTH-1:0] data_b;

    // Bien kiem thu va mo hinh tham chieu
    integer error_count;
    integer idx;
    reg [DATA_WIDTH-1:0] ref_regs [0:NUM_REGS-1];

    // Buoc 1: Gan DUT vao testbench
    reg_file #(
        .DATA_WIDTH(DATA_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .reg_wen(reg_wen),
        .addr_a(addr_a),
        .addr_b(addr_b),
        .addr_d(addr_d),
        .data_d(data_d),
        .data_a(data_a),
        .data_b(data_b)
    );

    // Tao xung clock chu ky 10 ns
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Task check_ports: so sanh gia tri doc duoc tren 2 cong A va B voi ky vong.
    task check_ports;
        input [1023:0]         test_name;
        input [REG_ADDR_WIDTH-1:0] in_addr_a;
        input [REG_ADDR_WIDTH-1:0] in_addr_b;
        input [DATA_WIDTH-1:0] exp_a;
        input [DATA_WIDTH-1:0] exp_b;
        begin
            addr_a = in_addr_a;
            addr_b = in_addr_b;
            #1;

            if ((data_a === exp_a) && (data_b === exp_b)) begin
                $display("[%0t] [PASS] %0s | A(x%0d)=0x%08h, B(x%0d)=0x%08h",
                         $time, test_name, in_addr_a, data_a, in_addr_b, data_b);
            end else begin
                $display("[%0t] [FAIL] %0s | A(x%0d)=0x%08h (exp 0x%08h), B(x%0d)=0x%08h (exp 0x%08h)",
                         $time, test_name, in_addr_a, data_a, exp_a, in_addr_b, data_b, exp_b);
                error_count = error_count + 1;
            end
        end
    endtask

    // Task check_ports_quiet: dung cho vong lap lon, chi in khi FAIL.
    task check_ports_quiet;
        input [1023:0]         test_name;
        input [REG_ADDR_WIDTH-1:0] in_addr_a;
        input [REG_ADDR_WIDTH-1:0] in_addr_b;
        input [DATA_WIDTH-1:0] exp_a;
        input [DATA_WIDTH-1:0] exp_b;
        begin
            addr_a = in_addr_a;
            addr_b = in_addr_b;
            #1;

            if ((data_a !== exp_a) || (data_b !== exp_b)) begin
                $display("[%0t] [FAIL] %0s | A(x%0d)=0x%08h (exp 0x%08h), B(x%0d)=0x%08h (exp 0x%08h)",
                         $time, test_name, in_addr_a, data_a, exp_a, in_addr_b, data_b, exp_b);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu chinh
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        rst_n       = 1'b0;
        reg_wen     = 1'b0;
        addr_a      = 5'd0;
        addr_b      = 5'd0;
        addr_d      = 5'd0;
        data_d      = 32'd0;

        for (idx = 0; idx < NUM_REGS; idx = idx + 1) begin
            ref_regs[idx] = 32'd0;
        end

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE reg_file", $time);
        $display("========================================");

        // RF-01a: Kiem tra reset bat dong bo muc thap ban dau (khong can doi posedge clk)
        #1;
        for (idx = 0; idx < NUM_REGS; idx = idx + 1) begin
            check_ports_quiet("RF-01a Reset ban dau", idx[4:0], idx[4:0], 32'd0, 32'd0);
        end
        rst_n = 1'b1;
        $display("[%0t] [PASS] RF-01a Reset bat dong bo ban dau tat ca x0..x31 ve 0", $time);

        // RF-02: Bao ve thanh ghi x0 (ghi vao x0 phai bi bo qua)
        @(negedge clk);
        reg_wen = 1'b1;
        addr_d  = 5'd0;
        data_d  = 32'hDEAD_BEEF;
        @(posedge clk);
        #1;
        reg_wen = 1'b0;
        check_ports("RF-02 Bao ve x0 luon bang 0", 5'd0, 5'd0, 32'd0, 32'd0);

        // RF-03: Ghi va doc tat ca 31 thanh ghi x1..x31
        for (idx = 1; idx < NUM_REGS; idx = idx + 1) begin
            @(negedge clk);
            reg_wen = 1'b1;
            addr_d  = idx[4:0];
            data_d  = 32'hA000_0000 + idx;
            @(posedge clk);
        end
        @(negedge clk);
        reg_wen = 1'b0;
        for (idx = 1; idx < NUM_REGS; idx = idx + 1) begin
            check_ports_quiet("RF-03 Ghi/doc x1..x31", idx[4:0], 5'd0, 32'hA000_0000 + idx, 32'd0);
        end
        $display("[%0t] [PASS] RF-03 Ghi va doc dung tat ca 31 thanh ghi x1..x31", $time);

        // RF-04: Kiem tra reg_wen = 0 (khong duoc ghi de)
        @(negedge clk);
        reg_wen = 1'b0;
        addr_d  = 5'd5;
        data_d  = 32'h1234_5678;
        @(posedge clk);
        #1;
        check_ports("RF-04 reg_wen=0 giu nguyen x5", 5'd5, 5'd0, 32'hA000_0005, 32'd0);

        // RF-05: Doc dong thoi cung 1 thanh ghi tren ca 2 cong A va B
        check_ports("RF-05 Doc cung x10 tren 2 cong", 5'd10, 5'd10, 32'hA000_000A, 32'hA000_000A);

        // RF-06: Doc va ghi cung dia chi trong 1 chu ky
        // Truoc posedge clk phai doc ra gia tri cu; sau posedge clk phai ra gia tri moi
        @(negedge clk);
        reg_wen = 1'b1;
        addr_d  = 5'd7;
        data_d  = 32'hCAFE_BABE;
        check_ports("RF-06a Truoc posedge doc gia tri cu", 5'd7, 5'd0, 32'hA000_0007, 32'd0);
        @(posedge clk);
        #1;
        reg_wen = 1'b0;
        check_ports("RF-06b Sau posedge doc gia tri moi", 5'd7, 5'd0, 32'hCAFE_BABE, 32'd0);

        // RF-01b: Reset bat dong bo sau khi da co du lieu (khong can doi posedge clk)
        @(negedge clk);
        rst_n = 1'b0;
        #1;
        check_ports("RF-01b Reset bat dong bo xoa x7 ngay lap tuc", 5'd7, 5'd10, 32'd0, 32'd0);
        rst_n = 1'b1;

        // RF-07: Kiem thu ngau nhien 200 chu ky doi chieu voi ref_regs
        for (idx = 0; idx < 200; idx = idx + 1) begin
            @(negedge clk);
            reg_wen = {$random} % 2;
            addr_d  = {$random} % NUM_REGS;
            data_d  = $random;
            addr_a  = {$random} % NUM_REGS;
            addr_b  = {$random} % NUM_REGS;
            #1;
            check_ports_quiet("RF-07a Random truoc posedge", addr_a, addr_b, ref_regs[addr_a], ref_regs[addr_b]);

            @(posedge clk);
            if (reg_wen && (addr_d != 5'd0)) begin
                ref_regs[addr_d] = data_d;
            end
            #1;
            check_ports_quiet("RF-07b Random sau posedge", addr_a, addr_b, ref_regs[addr_a], ref_regs[addr_b]);
        end
        $display("[%0t] [INFO] Da chay xong 200 chu ky ngau nhien", $time);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST reg_file DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST reg_file THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
