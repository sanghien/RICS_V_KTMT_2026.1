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

    // Buoc 1: Gan DUT riscv_top vao testbench (nap chuong trinh tb/prog_test.hex)
    riscv_top #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .IMEM_DEPTH(IMEM_DEPTH),
        .DMEM_DEPTH(DMEM_DEPTH),
        .PC_RESET(PC_RESET),
        .IMEM_INIT_FILE("tb/prog_test.hex")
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
                $display("[%0t] [PASS] %0s | actual = 0x%08h (%0d), expected = 0x%08h (%0d)",
                         $time, test_name, actual, actual, expected, expected);
            end else begin
                $display("[%0t] [FAIL] %0s | actual = 0x%08h (%0d), expected = 0x%08h (%0d)",
                         $time, test_name, actual, actual, expected, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu he thong
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        cycle_count = 0;
        rst_n       = 1'b0;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU HE THONG riscv_top", $time);
        $display("========================================");

        // Giu reset trong 1 chu ky roi tha reset
        #12;
        rst_n = 1'b1;

        // Chay chuong trinh toi khi PC dat toi 0x3C (toi da 100 chu ky de tranh treo)
        while ((debug_pc !== 32'h0000_003C) && (cycle_count < 100)) begin
            @(posedge clk);
            #1;
            cycle_count = cycle_count + 1;
        end

        $display("[%0t] [INFO] Chuong trinh ket thuc tai PC=0x%08h sau %0d chu ky",
                 $time, debug_pc, cycle_count);

        // Kiem tra trang thai thanh ghi va bo nho (doi chieu voi RIPES)
        check_val("SYS-01 PC dung tai done (0x3C)",      debug_pc,                    32'h0000_003C);
        check_val("SYS-02 x11 (tong 1..10 doc tu DMEM)", dut.u_reg_file.regs[11],     32'd55);
        check_val("SYS-03 DMEM[0] (luu bang sw)",        dut.u_data_mem.mem[0],       32'd55);
        check_val("SYS-04 x12 (lui + ori 0x12345678)",   dut.u_reg_file.regs[12],     32'h1234_5678);
        check_val("SYS-05 x13 (ket qua ham add_ten)",    dut.u_reg_file.regs[13],     32'd65);
        check_val("SYS-06 x1  (return addr 0x30)",       dut.u_reg_file.regs[1],      32'h0000_0030);
        check_val("SYS-07 x2  (bien dem i = 11)",        dut.u_reg_file.regs[2],      32'd11);
        check_val("SYS-08 x0  (luon bang 0)",            dut.u_reg_file.regs[0],      32'd0);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST riscv_top DEU PASS", $time);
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
