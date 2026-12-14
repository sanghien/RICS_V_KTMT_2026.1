module inst_mem #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter IMEM_DEPTH = 1024,
    parameter INIT_FILE  = ""
) (
    // Nhom dia chi dau vao
    input  wire [ADDR_WIDTH-1:0] addr,

    // Nhom ma lenh dau ra
    output wire [DATA_WIDTH-1:0] inst
);

    // Buoc 1: Dinh nghia lenh NOP mac dinh (addi x0, x0, 0) va mang bo nho ROM.
    localparam NOP_INST = 32'h0000_0013;

    reg [DATA_WIDTH-1:0] mem [0:IMEM_DEPTH-1];
    integer i;

    wire [ADDR_WIDTH-3:0] word_addr;

    // Buoc 2: Khoi tao toan bo bo nho ve NOP va nap chuong trinh tu file hex (neu co).
    initial begin
        for (i = 0; i < IMEM_DEPTH; i = i + 1) begin
            mem[i] = NOP_INST;
        end
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    // Buoc 3: Anh xa dia chi byte sang word va doc bat dong bo co kiem tra bien.
    assign word_addr = addr[ADDR_WIDTH-1:2];
    assign inst      = ({2'b00, word_addr} < IMEM_DEPTH) ? mem[word_addr] : NOP_INST;

endmodule
