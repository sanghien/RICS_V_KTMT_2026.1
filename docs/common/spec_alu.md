# Đặc tả Module: Arithmetic Logic Unit (ALU)

> **Module:** `alu`
> **File Verilog:** `src/common/alu.v`
> **File Testbench:** `tb/common/tb_alu.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 5.4 & 6.3)

---

## 1. Mô tả chức năng

ALU (Arithmetic Logic Unit) là khối mạch **tổ hợp thuần tuý (combinational logic)** thực hiện các phép toán số học, logic, dịch bit và so sánh trên hai toán hạng 32-bit `a` và `b` theo tín hiệu điều khiển `alu_sel`.

Trong datapath RV32I Single-Cycle (theo chuẩn CS 61C trong slides môn học), ALU đảm nhiệm:
- Tính toán cho các lệnh R-type và I-type arithmetic (`add`, `sub`, `sll`, `slt`, `sltu`, `xor`, `srl`, `sra`, `or`, `and` và bản `i`).
- Tính địa chỉ bộ nhớ cho `Load` / `Store` (`rs1 + imm`).
- Tính địa chỉ đích cho `Branch` / `JAL` / `JALR` / `AUIPC` (`PC + imm` hoặc `rs1 + imm`).
- Truyền thẳng giá trị `imm` cho lệnh `LUI` (chế độ `B-pass`).

> **Lưu ý:** Phép so sánh cho lệnh Branch (`beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu`) được tách ra khối **Branch Comparator** riêng theo thiết kế trong slides môn học, không dùng cờ `Zero` từ ALU.

---

## 2. Tham số (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `DATA_WIDTH` | `32` | Độ rộng dữ liệu đầu vào/ra (bit) |

---

## 3. Bảng Port I/O

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `a` | Input | `DATA_WIDTH` (32) | Toán hạng thứ nhất (từ `ASel` Mux: `Reg[rs1]` hoặc `PC`) |
| `b` | Input | `DATA_WIDTH` (32) | Toán hạng thứ hai (từ `BSel` Mux: `Reg[rs2]` hoặc `Imm`) |
| `alu_sel` | Input | `4` | Mã chọn phép toán (từ Control Unit — `ALUSel`) |
| `result` | Output | `DATA_WIDTH` (32) | Kết quả phép toán (`alu_result`) |

---

## 4. Hành vi logic

### 4.1. Bảng mã phép toán (`alu_sel`)

| `alu_sel` (bin) | `alu_sel` (hex) | Tên phép toán | Biểu thức Verilog / Hành vi | Lệnh RV32I sử dụng |
|-----------------|-----------------|---------------|-----------------------------|--------------------|
| `4'b0000` | `4'h0` | `ALU_ADD` | `a + b` | `add`, `addi`, Load, Store, Branch, `jal`, `jalr`, `auipc` |
| `4'b0001` | `4'h1` | `ALU_SUB` | `a - b` | `sub` |
| `4'b0010` | `4'h2` | `ALU_SLL` | `a << b[4:0]` | `sll`, `slli` |
| `4'b0011` | `4'h3` | `ALU_SLT` | `($signed(a) < $signed(b)) ? 32'd1 : 32'd0` | `slt`, `slti` |
| `4'b0100` | `4'h4` | `ALU_SLTU` | `(a < b) ? 32'd1 : 32'd0` | `sltu`, `sltiu` |
| `4'b0101` | `4'h5` | `ALU_XOR` | `a ^ b` | `xor`, `xori` |
| `4'b0110` | `4'h6` | `ALU_SRL` | `a >> b[4:0]` | `srl`, `srli` |
| `4'b0111` | `4'h7` | `ALU_SRA` | `$signed(a) >>> b[4:0]` | `sra`, `srai` |
| `4'b1000` | `4'h8` | `ALU_OR` | `a \| b` | `or`, `ori` |
| `4'b1001` | `4'h9` | `ALU_AND` | `a & b` | `and`, `andi` |
| `4'b1010` | `4'hA` | `ALU_PASS_B` | `b` | `lui` |
| `4'b1011` – `4'b1111` | `4'hB` – `4'hF` | Reserved | `32'd0` | Không dùng (tránh tạo latch) |

### 4.2. Chi tiết kỹ thuật

- Mạch tổ hợp hoàn toàn (`always @(*)`), không sử dụng `clk` hay `rst`.
- **Phép dịch bit (`SLL`, `SRL`, `SRA`):** Chỉ lấy 5 bit thấp `b[4:0]` làm số lượng bit dịch (0 đến 31) theo chuẩn RV32I.
- **Dịch phải số học (`SRA`):** Phải ép kiểu `$signed(a)` trước khi dùng toán tử `>>>` trong Verilog để đảm bảo chèn bit dấu (`a[31]`) vào bên trái.
- **So sánh có dấu (`SLT`):** Phải ép kiểu `$signed(a)` và `$signed(b)`.
- **Tràn số (Overflow):** Phép `ADD` và `SUB` thực hiện cộng/trừ modulo $2^{32}$ (wrap-around), không sinh ngoại lệ theo chuẩn RISC-V.

---

## 5. Trường hợp đặc biệt / Edge cases

1. **Dịch bit với `b >= 32`:** Ví dụ `b = 32'h0000_0021` (`33`), `b[4:0] = 5'd1` → chỉ dịch 1 bit, không bị ra 0 toàn bộ.
2. **Dịch phải số học (`SRA`) với số âm và số dương:**
   - `a = 32'h8000_0000`, `b = 4` → `result = 32'hF800_0000` (giữ bit dấu).
   - `a = 32'h7000_0000`, `b = 4` → `result = 32'h0700_0000` (chèn 0).
3. **So sánh `SLT` vs `SLTU` ở ranh giới dấu:**
   - `a = 32'hFFFF_FFFF` (-1 signed / max unsigned), `b = 32'd1`:
     - `SLT` → `1` (-1 < 1)
     - `SLTU` → `0` (4294967295 > 1)
4. **Tràn số `ADD` / `SUB`:**
   - `ADD`: `32'hFFFF_FFFF + 32'd1 = 32'h0000_0000`
   - `SUB`: `32'd0 - 32'd1 = 32'hFFFF_FFFF`
5. **Mã `alu_sel` không hợp lệ (`4'hB`..`4'hF`):** Phải trả về `32'd0` trong nhánh `default`, không giữ giá trị cũ (tránh infer latch khi tổng hợp).

---

## 6. Testbench Plan (`tb_alu.v`)

Testbench kiểm tra tự động (self-checking) với các nhóm test case:

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | `ALU_ADD` | Số dương + dương, dương + âm, âm + âm, tràn số (`0xFFFF_FFFF + 1`) |
| 2 | `ALU_SUB` | `a > b`, `a == b`, `a < b` (underflow `0 - 1`), số âm |
| 3 | `ALU_SLL` | Dịch 0 bit, dịch 1 bit, dịch 31 bit, `b = 33` (chỉ lấy `b[4:0]=1`) |
| 4 | `ALU_SLT` | Âm vs dương (`-1 < 1`), âm vs âm (`-5 < -1`), bằng nhau, `INT_MIN` vs `INT_MAX` |
| 5 | `ALU_SLTU` | `0 < 1`, `0xFFFF_FFFF` vs `1` (phải ra 0), bằng nhau |
| 6 | `ALU_XOR` | `a ^ a = 0`, `a ^ 0 = a`, `a ^ 0xFFFF_FFFF = ~a` |
| 7 | `ALU_SRL` | Dịch `0x8000_0000` sang phải 4 bit → `0x0800_0000` (chèn 0) |
| 8 | `ALU_SRA` | Dịch `0x8000_0000` sang phải 4 bit → `0xF800_0000` (chèn 1); dịch số dương |
| 9 | `ALU_OR` | Bitmask bất kỳ, với `0`, với `0xFFFF_FFFF` |
| 10 | `ALU_AND` | Bitmask bất kỳ, với `0`, với `0xFFFF_FFFF` |
| 11 | `ALU_PASS_B` | `a` bất kỳ, `b = 32'h1234_5000` → `result = 32'h1234_5000` |
| 12 | `Reserved` | `alu_sel = 4'hB..4'hF` → `result = 32'd0` |
| 13 | Randomized | 1000 vector ngẫu nhiên đối chiếu với model tham chiếu trong testbench |
