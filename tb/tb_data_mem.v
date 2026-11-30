`timescale 1ns/1ps

module tb_data_mem;
    // Tham so va tin hieu vao DUT
    localparam ADDR_WIDTH = 32;
    localparam DATA_WIDTH = 32;
    localparam DMEM_DEPTH = 1024;

    reg                   clk;
    reg                   rst_n;
    reg                   mem_rw;
    reg  [2:0]            funct3;
    reg  [ADDR_WIDTH-1:0] addr;
    reg  [DATA_WIDTH-1:0] data_w;

    // Tin hieu ra DUT
    wire [DATA_WIDTH-1:0] data_r;

    // Ma funct3 (dong bo voi module data_mem)
    localparam FUNCT3_LB  = 3'b000;
    localparam FUNCT3_LH  = 3'b001;
    localparam FUNCT3_LW  = 3'b010;
    localparam FUNCT3_LBU = 3'b100;
    localparam FUNCT3_LHU = 3'b101;

    localparam FUNCT3_SB  = 3'b000;
    localparam FUNCT3_SH  = 3'b001;
    localparam FUNCT3_SW  = 3'b010;

    // Bien kiem thu
    integer error_count;

    // Buoc 1: Gan DUT vao testbench
    data_mem #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .DMEM_DEPTH(DMEM_DEPTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .mem_rw(mem_rw),
        .funct3(funct3),
        .addr(addr),
        .data_w(data_w),
        .data_r(data_r)
    );

    // Tao xung clock chu ky 10 ns
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Task write_mem: ghi du lieu tai canh len clock.
    task write_mem;
        input [2:0]            in_funct3;
        input [ADDR_WIDTH-1:0] in_addr;
        input [DATA_WIDTH-1:0] in_data;
        begin
            @(negedge clk);
            mem_rw = 1'b1;
            funct3 = in_funct3;
            addr   = in_addr;
            data_w = in_data;
            @(posedge clk);
            #1;
            mem_rw = 1'b0;
        end
    endtask

    // Task check_read: doc du lieu bat dong bo va so sanh voi ky vong.
    task check_read;
        input [1023:0]         test_name;
        input [2:0]            in_funct3;
        input [ADDR_WIDTH-1:0] in_addr;
        input [DATA_WIDTH-1:0] expected;
        begin
            mem_rw = 1'b0;
            funct3 = in_funct3;
            addr   = in_addr;
            #1;

            if (data_r === expected) begin
                $display("[%0t] [PASS] %0s | addr=0x%08h -> data_r=0x%08h",
                         $time, test_name, in_addr, data_r);
            end else begin
                $display("[%0t] [FAIL] %0s | addr=0x%08h -> data_r=0x%08h (exp 0x%08h)",
                         $time, test_name, in_addr, data_r, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu chinh
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        rst_n       = 1'b0;
        mem_rw      = 1'b0;
        funct3      = FUNCT3_LW;
        addr        = 32'd0;
        data_w      = 32'd0;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE data_mem", $time);
        $display("========================================");

        // DM-01a: Reset bat dong bo ban dau
        #1;
        check_read("DM-01a Reset ban dau tai 0x00", FUNCT3_LW, 32'h0000_0000, 32'd0);
        rst_n = 1'b1;

        // DM-02: Ghi/doc word (sw & lw)
        write_mem(FUNCT3_SW, 32'h0000_0000, 32'h1234_5678);
        write_mem(FUNCT3_SW, 32'h0000_0004, 32'hDEAD_BEEF);
        check_read("DM-02a lw tai 0x00", FUNCT3_LW, 32'h0000_0000, 32'h1234_5678);
        check_read("DM-02b lw tai 0x04", FUNCT3_LW, 32'h0000_0004, 32'hDEAD_BEEF);

        // DM-03: Ghi byte (sb) tai 4 offset khac nhau (Little-Endian)
        write_mem(FUNCT3_SB, 32'h0000_0008, 32'h0000_00AA);
        write_mem(FUNCT3_SB, 32'h0000_0009, 32'h0000_00BB);
        write_mem(FUNCT3_SB, 32'h0000_000A, 32'h0000_00CC);
        write_mem(FUNCT3_SB, 32'h0000_000B, 32'h0000_00DD);
        check_read("DM-03 sb ghep thanh Little-Endian 0xDDCC_BBAA", FUNCT3_LW, 32'h0000_0008, 32'hDDCC_BBAA);

        // DM-04: Ghi halfword (sh) tai 2 offset
        write_mem(FUNCT3_SH, 32'h0000_000C, 32'h0000_1122);
        write_mem(FUNCT3_SH, 32'h0000_000E, 32'h0000_3344);
        check_read("DM-04 sh ghep thanh 0x3344_1122", FUNCT3_LW, 32'h0000_000C, 32'h3344_1122);

        // DM-05: Phan biet lb vs lbu va lh vs lhu (sign-extend vs zero-extend)
        write_mem(FUNCT3_SW, 32'h0000_0010, 32'h8001_7F85);
        check_read("DM-05a lb  byte 0x85 (am)",      FUNCT3_LB,  32'h0000_0010, 32'hFFFF_FF85);
        check_read("DM-05b lbu byte 0x85 (unsigned)",FUNCT3_LBU, 32'h0000_0010, 32'h0000_0085);
        check_read("DM-05c lb  byte 0x7F (duong)",   FUNCT3_LB,  32'h0000_0011, 32'h0000_007F);
        check_read("DM-05d lh  half 0x8001 (am)",    FUNCT3_LH,  32'h0000_0012, 32'hFFFF_8001);
        check_read("DM-05e lhu half 0x8001 (unsigned)",FUNCT3_LHU,32'h0000_0012, 32'h0000_8001);

        // DM-06: Bao ve ghi khi mem_rw = 0 va vuot bien
        @(negedge clk);
        mem_rw = 1'b0;
        funct3 = FUNCT3_SW;
        addr   = 32'h0000_0000;
        data_w = 32'h9999_9999;
        @(posedge clk);
        #1;
        check_read("DM-06a mem_rw=0 giu nguyen 0x00", FUNCT3_LW, 32'h0000_0000, 32'h1234_5678);

        write_mem(FUNCT3_SW, 32'h0000_1000, 32'hCAFE_BABE);
        check_read("DM-06b Vuot bien 0x1000 tra ve 0", FUNCT3_LW, 32'h0000_1000, 32'd0);

        // DM-01b: Reset bat dong bo giua chung
        @(negedge clk);
        rst_n = 1'b0;
        #1;
        check_read("DM-01b Reset bat dong bo xoa 0x00", FUNCT3_LW, 32'h0000_0000, 32'd0);
        rst_n = 1'b1;

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST data_mem DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST data_mem THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
