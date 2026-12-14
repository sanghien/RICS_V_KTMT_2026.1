# Đặc tả Module: Control Unit

> **Module:** `control_unit`
> **File Verilog:** `src/common/control_unit.v`
> **File Testbench:** `tb/common/tb_control_unit.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 5.8 & 6.1–6.5; Chapter 3 Slide 79)

---

## 1. Mô tả chức năng

Control Unit (`control_unit`) là khối **mạch tổ hợp thuần tuý (combinational logic)** đóng vai trò "bộ não" của bộ xử lý:
- Giải mã các trường của lệnh 32-bit `inst[31:0]` (`opcode = inst[6:0]`, `funct3 = inst[14:12]`, `funct7[5] = inst[30]`).
- Kết hợp với kết quả so sánh `br_eq`, `br_lt` từ `branch_comp` để quyết định điều kiện rẽ nhánh `pc_sel`.
- Sinh ra toàn bộ 9 tín hiệu điều khiển datapath cho tất cả 37 lệnh RV32I.

---

## 2. Bảng Port I/O

> Tên tín hiệu khớp hoàn toàn với slides môn học và mục 6.1 trong [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md).

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `inst` | Input | `32` | Mã lệnh 32-bit từ `inst_mem` (dùng `inst[6:0]`, `inst[14:12]`, `inst[30]`) |
| `br_eq` | Input | `1` | Cờ bằng (`BrEq`) từ `branch_comp` |
| `br_lt` | Input | `1` | Cờ nhỏ hơn (`BrLT`) từ `branch_comp` |
| `pc_sel` | Output | `1` | Chọn nguồn `next_pc`: `0` = `pc + 4`, `1` = `alu_result` (taken) |
| `imm_sel` | Output | `3` | Chọn định dạng cho `imm_gen` (`I=000, S=001, B=010, U=011, J=100`) |
| `reg_wen` | Output | `1` | Cho phép ghi `reg_file`: `0` = không ghi, `1` = ghi |
| `br_un` | Output | `1` | Chế độ so sánh cho `branch_comp`: `0` = signed, `1` = unsigned |
| `a_sel` | Output | `1` | Chọn toán hạng `a` của ALU: `0` = `Reg[rs1]`, `1` = `PC` |
| `b_sel` | Output | `1` | Chọn toán hạng `b` của ALU: `0` = `Reg[rs2]`, `1` = `Imm` |
| `alu_sel` | Output | `4` | Chọn phép toán cho `alu` (`4'b0000`..`4'b1010`) |
| `mem_rw` | Output | `1` | Điều khiển `data_mem`: `0` = Read, `1` = Write |
| `wb_sel` | Output | `2` | Chọn nguồn ghi lại `reg_file`: `00` = `mem`, `01` = `alu`, `10` = `pc+4` |

---

## 3. Hành vi logic

### 3.1. Bảng giải mã theo `opcode` (`inst[6:0]`)

| Nhóm lệnh | `opcode` | `pc_sel` | `imm_sel` | `reg_wen` | `br_un` | `a_sel` | `b_sel` | `alu_sel` | `mem_rw` | `wb_sel` |
|-----------|----------|----------|-----------|-----------|---------|---------|---------|-----------|----------|----------|
| **R-type** | `0110011` | `0` | `000` (*) | `1` | `0` (*) | `0` (`rs1`) | `0` (`rs2`) | Xem 3.2 | `0` | `01` (`alu`) |
| **I-arith** | `0010011` | `0` | `000` (`I`) | `1` | `0` (*) | `0` (`rs1`) | `1` (`imm`) | Xem 3.2 | `0` | `01` (`alu`) |
| **Load** | `0000011` | `0` | `000` (`I`) | `1` | `0` (*) | `0` (`rs1`) | `1` (`imm`) | `ADD` | `0` | `00` (`mem`) |
| **Store** | `0100011` | `0` | `001` (`S`) | `0` | `0` (*) | `0` (`rs1`) | `1` (`imm`) | `ADD` | `1` | `01` (*) |
| **Branch** | `1100011` | Xem 3.3 | `010` (`B`) | `0` | `funct3[1]` | `1` (`PC`) | `1` (`imm`) | `ADD` | `0` | `01` (*) |
| **JAL** | `1101111` | `1` | `100` (`J`) | `1` | `0` (*) | `1` (`PC`) | `1` (`imm`) | `ADD` | `0` | `10` (`pc+4`) |
| **JALR** | `1100111` | `1` | `000` (`I`) | `1` | `0` (*) | `0` (`rs1`) | `1` (`imm`) | `ADD` | `0` | `10` (`pc+4`) |
| **LUI** | `0110111` | `0` | `011` (`U`) | `1` | `0` (*) | `0` (*) | `1` (`imm`) | `PASS_B` | `0` | `01` (`alu`) |
| **AUIPC** | `0010111` | `0` | `011` (`U`) | `1` | `0` (*) | `1` (`PC`) | `1` (`imm`) | `ADD` | `0` | `01` (`alu`) |
| **Khác** | Default | `0` | `000` | `0` | `0` | `0` | `0` | `ADD` | `0` | `01` |

*(Các giá trị mặc định an toàn đặt về `0` khi không dùng để tránh tạo latch và dễ kiểm thử).*

### 3.2. Giải mã `alu_sel` cho R-type và I-arith (`funct3` + `inst[30]`)

| `funct3` | R-type (`0110011`) | I-arith (`0010011`) |
|----------|--------------------|---------------------|
| `000` | `inst[30] ? ALU_SUB : ALU_ADD` | `ALU_ADD` *(luôn cộng, bỏ qua `inst[30]`)* |
| `001` | `ALU_SLL` | `ALU_SLL` |
| `010` | `ALU_SLT` | `ALU_SLT` |
| `011` | `ALU_SLTU` | `ALU_SLTU` |
| `100` | `ALU_XOR` | `ALU_XOR` |
| `101` | `inst[30] ? ALU_SRA : ALU_SRL` | `inst[30] ? ALU_SRA : ALU_SRL` |
| `110` | `ALU_OR` | `ALU_OR` |
| `111` | `ALU_AND` | `ALU_AND` |

### 3.3. Giải mã `pc_sel` và `br_un` cho Branch (`1100011`)

| Lệnh | `funct3` | `br_un` (`funct3[1]`) | `pc_sel` |
|-------|----------|-----------------------|----------|
| `beq` | `000` | `0` | `br_eq` |
| `bne` | `001` | `0` | `~br_eq` |
| `blt` | `100` | `0` | `br_lt` |
| `bge` | `101` | `0` | `~br_lt` |
| `bltu` | `110` | `1` | `br_lt` |
| `bgeu` | `111` | `1` | `~br_lt` |
| Khác | — | `0` | `0` |

---

## 4. Trường hợp đặc biệt / Edge cases

1. **Lệnh `addi` với số âm (bit `inst[30] == 1`):**
   - Trong I-arith, `inst[30]` thuộc phần `imm[10]`, **không phải** bit chọn `SUB`! Vì vậy khi `opcode = 0010011` và `funct3 = 000`, `alu_sel` **bắt buộc** luôn là `ALU_ADD` bất kể `inst[30]` bằng 0 hay 1.
2. **Lệnh `slli` / `srli` / `srai`:**
   - Riêng `funct3 = 101` trong I-arith dùng `inst[30]` để phân biệt `srli` (`0`) và `srai` (`1`).
3. **Opcode không hợp lệ / chưa hỗ trợ (ví dụ `ecall` `1110011`):**
   - Nhánh `default` phải đặt `reg_wen = 0`, `mem_rw = 0`, `pc_sel = 0` để không ghi bừa vào `reg_file` hay `data_mem`.
4. **Tránh latch:**
   - Gán giá trị mặc định cho tất cả 9 tín hiệu output ngay đầu khối `always @(*)`.

---

## 5. Testbench Plan (`tb_control_unit.v`)

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | **R-type (10 lệnh)** | Kiểm tra đủ `add`, `sub`, `sll`, `slt`, `sltu`, `xor`, `srl`, `sra`, `or`, `and` |
| 2 | **I-arith (9 lệnh)** | Kiểm tra đủ 9 lệnh, đặc biệt test `addi` với số âm (`inst[30]=1`) vẫn phải ra `ALU_ADD` |
| 3 | **Load & Store** | `lw`/`lb` (`mem_rw=0, reg_wen=1, wb_sel=00`) và `sw`/`sb` (`mem_rw=1, reg_wen=0`) |
| 4 | **Branch (6 lệnh)** | Test cả 2 trạng thái taken/not-taken cho `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu` + kiểm tra `br_un` |
| 5 | **Jump & Upper Imm** | `jal` (`wb_sel=10, imm_sel=J, a_sel=1`), `jalr` (`wb_sel=10, imm_sel=I, a_sel=0`), `lui` (`ALU_PASS_B`), `auipc` (`a_sel=1, ALU_ADD`) |
| 6 | **Opcode không hợp lệ** | `opcode = 7'b1110011` (`ecall`) hoặc `7'b0000000` → `reg_wen=0`, `mem_rw=0`, `pc_sel=0` |
