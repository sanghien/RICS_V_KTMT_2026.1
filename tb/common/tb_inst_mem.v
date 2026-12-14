`timescale 1ns/1ps

module tb_inst_mem;
    // Tham so va tin hieu vao DUT
    localparam ADDR_WIDTH = 32;
    localparam DATA_WIDTH = 32;
    localparam IMEM_DEPTH = 1024;

    reg [ADDR_WIDTH-1:0] addr;

    // Tin hieu ra DUT
    wire [DATA_WIDTH-1:0] inst;

    // Bien kiem thu
    localparam NOP_INST = 32'h0000_0013;
    integer error_count;

    // Buoc 1: Gan DUT vao testbench (nap chuong trinh mau tu tb/common/test_imem.hex)
    inst_mem #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .IMEM_DEPTH(IMEM_DEPTH),
        .INIT_FILE("tb/common/test_imem.hex")
    ) dut (
        .addr(addr),
        .inst(inst)
    );

    // Task check_inst: ap dung dia chi va so sanh ma lenh doc duoc voi ky vong.
    task check_inst;
        input [1023:0]         test_name;
        input [ADDR_WIDTH-1:0] in_addr;
        input [DATA_WIDTH-1:0] expected;
        begin
            addr = in_addr;
            #1;

            if (inst === expected) begin
                $display("[%0t] [PASS] %0s | addr = 0x%08h -> inst = 0x%08h",
                         $time, test_name, in_addr, inst);
            end else begin
                $display("[%0t] [FAIL] %0s | addr = 0x%08h -> inst = 0x%08h (exp 0x%08h)",
                         $time, test_name, in_addr, inst, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    // Chuong trinh kiem thu chinh
    initial begin
        $timeformat(-9, 0, " ns", 10);

        error_count = 0;
        addr        = 32'd0;
        #1;

        $display("========================================");
        $display("[%0t] BAT DAU KIEM THU MODULE inst_mem", $time);
        $display("========================================");

        // IM-01: Doc tuan tu cac lenh da nap tu file hex
        check_inst("IM-01a Doc lenh tai 0x0000_0000", 32'h0000_0000, 32'h0050_0093);
        check_inst("IM-01b Doc lenh tai 0x0000_0004", 32'h0000_0004, 32'h00a0_0113);
        check_inst("IM-01c Doc lenh tai 0x0000_0008", 32'h0000_0008, 32'h0020_81b3);
        check_inst("IM-01d Doc lenh tai 0x0000_000C", 32'h0000_000C, 32'hfe01_8ce3);

        // IM-02: Vung nho chua nap code phai tra ve NOP
        check_inst("IM-02 Vung nho chua ghi tra NOP",  32'h0000_0100, NOP_INST);

        // IM-03: Kiem tra dia chi bien cuoi cung (IMEM_DEPTH - 1) * 4
        dut.mem[IMEM_DEPTH-1] = 32'hDEAD_BEEF;
        check_inst("IM-03 Dia chi bien cuoi 0x0FFC",  32'h0000_0FFC, 32'hDEAD_BEEF);

        // IM-04: Vuot bien bo nho phai tra ve NOP
        check_inst("IM-04a Vuot bien 0x0000_1000",     32'h0000_1000, NOP_INST);
        check_inst("IM-04b Vuot bien 0xFFFF_FFFC",     32'hFFFF_FFFC, NOP_INST);

        // IM-05: Kiem tra word-alignment (bo qua 2 bit thap addr[1:0])
        check_inst("IM-05a Misaligned 0x0000_0005",    32'h0000_0005, 32'h00a0_0113);
        check_inst("IM-05b Misaligned 0x0000_0006",    32'h0000_0006, 32'h00a0_0113);
        check_inst("IM-05c Misaligned 0x0000_0007",    32'h0000_0007, 32'h00a0_0113);

        // Ket qua cuoi cung
        if (error_count == 0) begin
            $display("========================================");
            $display("[%0t] TAT CA TEST inst_mem DEU PASS", $time);
            $display("========================================");
        end else begin
            $display("========================================");
            $display("[%0t] TEST inst_mem THAT BAI: %0d loi", $time, error_count);
            $display("========================================");
        end

        #20;
        $stop;
    end

endmodule
