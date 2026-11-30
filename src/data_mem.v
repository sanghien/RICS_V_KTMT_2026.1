module data_mem #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter DMEM_DEPTH = 1024
) (
    // Nhom tin hieu dong ho va reset
    input  wire                  clk,
    input  wire                  rst_n,

    // Nhom dieu khien va dia chi
    input  wire                  mem_rw,
    input  wire [2:0]            funct3,
    input  wire [ADDR_WIDTH-1:0] addr,

    // Nhom du lieu vao/ra
    input  wire [DATA_WIDTH-1:0] data_w,
    output reg  [DATA_WIDTH-1:0] data_r
);

    // Buoc 1: Dinh nghia ma funct3 cho cac lenh Load/Store va mang RAM.
    localparam FUNCT3_LB  = 3'b000;
    localparam FUNCT3_LH  = 3'b001;
    localparam FUNCT3_LW  = 3'b010;
    localparam FUNCT3_LBU = 3'b100;
    localparam FUNCT3_LHU = 3'b101;

    localparam FUNCT3_SB  = 3'b000;
    localparam FUNCT3_SH  = 3'b001;
    localparam FUNCT3_SW  = 3'b010;

    reg [DATA_WIDTH-1:0] mem [0:DMEM_DEPTH-1];
    integer i;

    wire [ADDR_WIDTH-3:0] word_addr;
    wire [1:0]            byte_offset;
    wire                  addr_valid;
    wire [DATA_WIDTH-1:0] word_data;

    reg [7:0]  selected_byte;
    reg [15:0] selected_half;

    // Buoc 2: Anh xa dia chi byte sang word va kiem tra bien bo nho.
    assign word_addr   = addr[ADDR_WIDTH-1:2];
    assign byte_offset = addr[1:0];
    assign addr_valid  = ({2'b00, word_addr} < DMEM_DEPTH);
    assign word_data   = addr_valid ? mem[word_addr] : {DATA_WIDTH{1'b0}};

    // Buoc 3: Trich xuat byte/halfword va mo rong dau khi doc (combinational read).
    always @(*) begin
        case (byte_offset)
            2'b00:   selected_byte = word_data[7:0];
            2'b01:   selected_byte = word_data[15:8];
            2'b10:   selected_byte = word_data[23:16];
            default: selected_byte = word_data[31:24];
        endcase

        selected_half = addr[1] ? word_data[31:16] : word_data[15:0];

        case (funct3)
            FUNCT3_LB:  data_r = {{24{selected_byte[7]}}, selected_byte};
            FUNCT3_LH:  data_r = {{16{selected_half[15]}}, selected_half};
            FUNCT3_LW:  data_r = word_data;
            FUNCT3_LBU: data_r = {24'd0, selected_byte};
            FUNCT3_LHU: data_r = {16'd0, selected_half};
            default:    data_r = {DATA_WIDTH{1'b0}};
        endcase
    end

    // Buoc 4: Ghi du lieu tai canh len clock va reset bat dong bo muc thap.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < DMEM_DEPTH; i = i + 1) begin
                mem[i] <= {DATA_WIDTH{1'b0}};
            end
        end else if (mem_rw && addr_valid) begin
            case (funct3)
                FUNCT3_SB: begin
                    case (byte_offset)
                        2'b00:   mem[word_addr][7:0]   <= data_w[7:0];
                        2'b01:   mem[word_addr][15:8]  <= data_w[7:0];
                        2'b10:   mem[word_addr][23:16] <= data_w[7:0];
                        default: mem[word_addr][31:24] <= data_w[7:0];
                    endcase
                end
                FUNCT3_SH: begin
                    if (addr[1]) begin
                        mem[word_addr][31:16] <= data_w[15:0];
                    end else begin
                        mem[word_addr][15:0]  <= data_w[15:0];
                    end
                end
                FUNCT3_SW: begin
                    mem[word_addr] <= data_w;
                end
                default: ;
            endcase
        end
    end

endmodule
