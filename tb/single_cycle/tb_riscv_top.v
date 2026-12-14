`timescale 1ns/1ps

module tb_riscv_top;
    // Tham so he thong
    localparam ADDR_WIDTH     = 32;
    localparam DATA_WIDTH     = 32;
    localparam REG_ADDR_WIDTH = 5;
    localparam IMEM_DEPTH     = 1024;
    localparam DMEM_DEPTH     = 1024;
    localparam PC_RESET       = 32'h0000_0000;

    reg                   clk;
    reg                   rst_n;

    wire [ADDR_WIDTH-1:0] debug_pc;
    wire [DATA_WIDTH-1:0] debug_inst;
    wire [DATA_WIDTH-1:0] debug_alu_result;

    // Bien kiem thu
    integer error_count;
    integer cycle_count;
    integer i;
    reg [DATA_WIDTH-1:0] exp_fib [0:10];

    // Buoc 1: Gan DUT riscv_top vao testbench (nap chuong trinh dau tien tb/programs/prog_test.hex)
    riscv_top #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .IMEM_DEPTH(IMEM_DEPTH),
        .DMEM_DEPTH(DMEM_DEPTH),
        .PC_RESET(PC_RESET),
        .IMEM_INIT_FILE("tb/programs/prog_test.hex")
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .debug_pc(debug_pc),
        .debug_inst(debug_inst),
        .debug_alu_result(debug_alu_result)
    );

    // Tao xung clock chu ky 10 ns
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Task check_val: so sanh gia tri thanh ghi/bo nho voi ket qua ky vong.
    task check_val;
        input [1023:0]         test_name;
        input [DATA_WIDTH-1:0] actual;
        input [DATA_WIDTH-1:0] expected;
        begin
            if (actual === expected) begin
                $display("[%0t] [PASS] %0s | actual = 0x%08h (%0d)",
                         $time, test_name, actual, actual);
            end else begin
                $display("[%0t] [FAIL] %0s | actual = 0x%08h (%0d), expected = 0x%08h (%0d)",
                         $time, test_name, actual, actual, expected, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Task run_until_pc: chay CPU toi khi PC dat toi dia chi dung (hoac het max_cycles).
    task run_until_pc;
        input [ADDR_WIDTH-1:0] stop_pc;
        input integer          max_cycles;
        begin
            cycle_count = 0;
            while ((debug_pc !== stop_pc) && (cycle_count < max_cycles)) begin
                @(posedge clk);
                #1;
                cycle_count = cycle_count + 1;
            end
            $display("[%0t] [INFO] Dung tai PC=0x%08h sau %0d chu ky",
                     $time, debug_pc, cycle_count);
        end
    endtask

    // Chuong trinh kiem thu he thong (3 chuong trinh lien tiep)
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        rst_n       = 1'b0;

        exp_fib[0]  = 32'd0;  exp_fib[1]  = 32'd1;  exp_fib[2]  = 32'd1;
        exp_fib[3]  = 32'd2;  exp_fib[4]  = 32'd3;  exp_fib[5]  = 32'd5;
        exp_fib[6]  = 32'd8;  exp_fib[7]  = 32'd13; exp_fib[8]  = 32'd21;
        exp_fib[9]  = 32'd34; exp_fib[10] = 32'd55;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU HE THONG riscv_top", $time);
        $display("========================================");

        // --------------------------------------------------------------------
        // BAI 1: prog_test.hex (Tong 1..10, sw/lw, lui+ori, jal/jalr)
        // --------------------------------------------------------------------
        $display("--- [BAI 1] tb/programs/prog_test.hex ---");
        #12;
        rst_n = 1'b1;
        run_until_pc(32'h0000_003C, 100);

        check_val("SYS1-01 PC dung tai 0x3C",           debug_pc,                32'h0000_003C);
        check_val("SYS1-02 x11 (tong 1..10 tu DMEM)",    dut.u_reg_file.regs[11], 32'd55);
        check_val("SYS1-03 DMEM[0] (luu bang sw)",      dut.u_data_mem.mem[0],   32'd55);
        check_val("SYS1-04 x12 (lui + ori)",            dut.u_reg_file.regs[12], 32'h1234_5678);
        check_val("SYS1-05 x13 (ham add_ten)",          dut.u_reg_file.regs[13], 32'd65);
        check_val("SYS1-06 x1  (return addr 0x30)",     dut.u_reg_file.regs[1],  32'h0000_0030);

        // --------------------------------------------------------------------
        // BAI 2: prog_fib.hex (Day Fibonacci F0..F10 luu trong DMEM[0..10])
        // --------------------------------------------------------------------
        $display("--- [BAI 2] tb/programs/prog_fib.hex ---");
        @(negedge clk);
        rst_n = 1'b0;
        for (i = 0; i < IMEM_DEPTH; i = i + 1) begin
            dut.u_inst_mem.mem[i] = 32'h0000_0013;
        end
        $readmemh("tb/programs/prog_fib.hex", dut.u_inst_mem.mem);
        #5;
        rst_n = 1'b1;
        run_until_pc(32'h0000_003C, 200);

        check_val("SYS2-01 PC dung tai 0x3C", debug_pc, 32'h0000_003C);
        for (i = 0; i <= 10; i = i + 1) begin
            check_val("SYS2-02 DMEM[i] Fibonacci", dut.u_data_mem.mem[i], exp_fib[i]);
        end

        // --------------------------------------------------------------------
        // BAI 3: prog_all_isa.hex (Kiem tra cac lenh RV32I con lai)
        // --------------------------------------------------------------------
        $display("--- [BAI 3] tb/programs/prog_all_isa.hex ---");
        @(negedge clk);
        rst_n = 1'b0;
        for (i = 0; i < IMEM_DEPTH; i = i + 1) begin
            dut.u_inst_mem.mem[i] = 32'h0000_0013;
        end
        $readmemh("tb/programs/prog_all_isa.hex", dut.u_inst_mem.mem);
        #5;
        rst_n = 1'b1;
        run_until_pc(32'h0000_009C, 100);

        check_val("SYS3-01 PC dung tai 0x9C",       debug_pc,                32'h0000_009C);
        check_val("SYS3-02 sub   x4  = 7",          dut.u_reg_file.regs[4],  32'd7);
        check_val("SYS3-03 sll   x5  = 80",         dut.u_reg_file.regs[5],  32'd80);
        check_val("SYS3-04 slt   x6  = 1",          dut.u_reg_file.regs[6],  32'd1);
        check_val("SYS3-05 sltu  x7  = 0",          dut.u_reg_file.regs[7],  32'd0);
        check_val("SYS3-06 xor   x8  = 9",          dut.u_reg_file.regs[8],  32'd9);
        check_val("SYS3-07 srl   x9  = 10",         dut.u_reg_file.regs[9],  32'd10);
        check_val("SYS3-08 sra   x10 = -1",         dut.u_reg_file.regs[10], 32'hFFFF_FFFF);
        check_val("SYS3-09 or    x11 = 11",         dut.u_reg_file.regs[11], 32'd11);
        check_val("SYS3-10 and   x12 = 2",          dut.u_reg_file.regs[12], 32'd2);
        check_val("SYS3-11 slti  x13 = 0",          dut.u_reg_file.regs[13], 32'd0);
        check_val("SYS3-12 sltiu x14 = 0",          dut.u_reg_file.regs[14], 32'd0);
        check_val("SYS3-13 xori  x15 = 5",          dut.u_reg_file.regs[15], 32'd5);
        check_val("SYS3-14 andi  x16 = 2",          dut.u_reg_file.regs[16], 32'd2);
        check_val("SYS3-15 srli  x17 = 5",          dut.u_reg_file.regs[17], 32'd5);
        check_val("SYS3-16 srai  x18 = -2",         dut.u_reg_file.regs[18], 32'hFFFF_FFFE);
        check_val("SYS3-17 lb    x21 = 0xFFFFFF85", dut.u_reg_file.regs[21], 32'hFFFF_FF85);
        check_val("SYS3-18 lbu   x22 = 0x00000085", dut.u_reg_file.regs[22], 32'h0000_0085);
        check_val("SYS3-19 lh    x23 = 0xFFFFF801", dut.u_reg_file.regs[23], 32'hFFFF_F801);
        check_val("SYS3-20 lhu   x24 = 0x0000F801", dut.u_reg_file.regs[24], 32'h0000_F801);
        check_val("SYS3-21 branch pass flag x25=1", dut.u_reg_file.regs[25], 32'd1);
        check_val("SYS3-22 auipc x26 = 0x1094",     dut.u_reg_file.regs[26], 32'h0000_1094);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST riscv_top (3 BAI) DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST riscv_top THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
