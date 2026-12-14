# Đặc tả Module: Branch Comparator (BrComp)

> **Module:** `branch_comp`
> **File Verilog:** `src/common/branch_comp.v`
> **File Testbench:** `tb/common/tb_branch_comp.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 5.6, 6.1 & 6.5; Chapter 3 Slide 53–54)

---

## 1. Mô tả chức năng

Branch Comparator (`branch_comp`) là khối **mạch tổ hợp thuần tuý (combinational logic)** dùng để so sánh trực tiếp hai toán hạng 32-bit `a` (`Reg[rs1]`) và `b` (`Reg[rs2]`) phục vụ cho 6 lệnh rẽ nhánh có điều kiện (`beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu`).

> **Lý do tách riêng khỏi ALU (theo slides môn học):** Trong lệnh Branch, ALU đã bận thực hiện phép cộng `PC + Imm` để tính địa chỉ đích nhảy, nên cần một bộ so sánh riêng chạy song song để quyết định điều kiện nhảy.

---

## 2. Tham số (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `DATA_WIDTH` | `32` | Độ rộng hai toán hạng so sánh (bit) |

---

## 3. Bảng Port I/O

> Tên tín hiệu tương ứng với sơ đồ datapath trong slides (`A`, `B`, `BrUn`, `BrEq`, `BrLT`).

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `a` | Input | `DATA_WIDTH` (32) | Toán hạng thứ nhất (`Reg[rs1]` từ `reg_file`) |
| `b` | Input | `DATA_WIDTH` (32) | Toán hạng thứ hai (`Reg[rs2]` từ `reg_file`) |
| `br_un` | Input | `1` | Chế độ so sánh (`BrUn` từ `control_unit`): `0` = có dấu (signed), `1` = không dấu (unsigned) |
| `br_eq` | Output | `1` | Kết quả bằng (`BrEq`): `1` nếu `a == b`, ngược lại `0` |
| `br_lt` | Output | `1` | Kết quả nhỏ hơn (`BrLT`): `1` nếu `a < b` (theo chế độ `br_un`), ngược lại `0` |

---

## 4. Hành vi logic

### 4.1. Biểu thức tổ hợp

```text
br_eq = (a == b)
br_lt = br_un ? (a < b) : ($signed(a) < $signed(b))
```

### 4.2. Cách `control_unit` sử dụng `br_eq` và `br_lt`

| Lệnh Branch | `funct3` | `br_un` | Điều kiện nhảy (`PCSel = 1`) |
|-------------|----------|---------|------------------------------|
| `beq` | `000` | `*` (0) | `br_eq == 1` |
| `bne` | `001` | `*` (0) | `br_eq == 0` |
| `blt` | `100` | `0` (signed) | `br_lt == 1` |
| `bge` | `101` | `0` (signed) | `br_lt == 0` (vì $a \ge b \iff \neg(a < b)$) |
| `bltu` | `110` | `1` (unsigned) | `br_lt == 1` |
| `bgeu` | `111` | `1` (unsigned) | `br_lt == 0` |

---

## 5. Trường hợp đặc biệt / Edge cases

1. **Ranh giới dấu (`0xFFFF_FFFF` vs `32'd1`):**
   - Khi `br_un = 0` (signed): `-1 < 1` → `br_lt = 1`, `br_eq = 0`.
   - Khi `br_un = 1` (unsigned): `4294967295 > 1` → `br_lt = 0`, `br_eq = 0`.
2. **Hai số bằng nhau (`a == b`):**
   - `br_eq = 1`, `br_lt = 0` ở cả hai chế độ `br_un = 0` và `br_un = 1` (kể cả `0 == 0` và `0x8000_0000 == 0x8000_0000`).
3. **Giá trị cực trị `INT_MIN` vs `INT_MAX` (`0x8000_0000` vs `0x7FFF_FFFF`):**
   - Signed (`br_un = 0`): `INT_MIN < INT_MAX` → `br_lt = 1`.
   - Unsigned (`br_un = 1`): `0x8000_0000 > 0x7FFF_FFFF` → `br_lt = 0`.

---

## 6. Testbench Plan (`tb_branch_comp.v`)

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | **So sánh bằng (`br_eq`)** | `0 == 0`, số dương bằng nhau, số âm bằng nhau (`0xFFFF_FFFF`), khác nhau (`br_un = 0` & `1`) |
| 2 | **So sánh có dấu (`br_un = 0`)** | Dương < dương, âm < dương (`-1 < 1`), âm < âm (`-10 < -2`), `INT_MIN < INT_MAX`, `a > b` |
| 3 | **So sánh không dấu (`br_un = 1`)** | `0 < 1`, `0xFFFF_FFFF > 1`, `0x8000_0000 > 0x7FFF_FFFF`, `10 < 20` |
| 4 | **Randomized** | 500 vector ngẫu nhiên cho cả `br_un = 0` và `br_un = 1` đối chiếu với model tham chiếu |
