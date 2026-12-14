module branch_comp #(
    parameter DATA_WIDTH = 32
) (
    // Nhom dau vao du lieu va che do so sanh
    input  wire [DATA_WIDTH-1:0] a,
    input  wire [DATA_WIDTH-1:0] b,
    input  wire                  br_un,

    // Nhom co ket qua so sanh dau ra
    output wire                  br_eq,
    output wire                  br_lt
);

    // Buoc 1: So sanh bang nhau (giong nhau cho ca co dau va khong dau).
    assign br_eq = (a == b);

    // Buoc 2: So sanh nho hon tuy theo che do co dau (br_un=0) hay khong dau (br_un=1).
    assign br_lt = br_un ? (a < b) : ($signed(a) < $signed(b));

endmodule
