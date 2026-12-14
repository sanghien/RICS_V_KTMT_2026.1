# Đặc tả Module: Immediate Generator (ImmGen)

> **Module:** `imm_gen`
> **File Verilog:** `src/common/imm_gen.v`
> **File Testbench:** `tb/common/tb_imm_gen.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 3.1, 5.5 & 6.4)

---

## 1. Mô tả chức năng

Immediate Generator (`imm_gen`) là khối **mạch tổ hợp thuần tuý (combinational logic)** có nhiệm vụ trích xuất, sắp xếp lại đúng thứ tự bit và mở rộng dấu (**sign-extension**) thành số 32-bit hoàn chỉnh từ mã lệnh `inst[31:0]` theo tín hiệu điều khiển `imm_sel`:

- **I-type:** dùng cho `addi`, `slti`, `sltiu`, `xori`, `ori`, `andi`, `slli`, `srli`, `srai`, Load (`lb`..`lhu`), `jalr`.
- **S-type:** dùng cho Store (`sb`, `sh`, `sw`).
- **B-type:** dùng cho Branch (`beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu`).
- **U-type:** dùng cho `lui`, `auipc`.
- **J-type:** dùng cho `jal`.

*(Lệnh R-type không sử dụng hằng số immediate).*

---

## 2. Tham số (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `DATA_WIDTH` | `32` | Độ rộng mã lệnh đầu vào và immediate đầu ra (bit) |

---

## 3. Bảng Port I/O

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `inst` | Input | `DATA_WIDTH` (32) | Mã lệnh 32-bit từ `inst_mem` (dùng các bit `inst[31:7]`) |
| `imm_sel` | Input | `3` | Mã chọn định dạng immediate (`ImmSel` từ `control_unit`) |
| `imm` | Output | `DATA_WIDTH` (32) | Giá trị immediate 32-bit hoàn chỉnh (`imm[31:0]`) |

---

## 4. Hành vi logic

### 4.1. Bảng giải mã `imm_sel`

| `imm_sel` (bin) | Tên | Định dạng | Biểu thức ghép bit (32-bit) | Dải giá trị |
|-----------------|-----|-----------|----------------------------|-------------|
| `3'b000` | `IMM_I` | I-type | `{{21{inst[31]}}, inst[30:20]}` | `[-2048, +2047]` |
| `3'b001` | `IMM_S` | S-type | `{{21{inst[31]}}, inst[30:25], inst[11:7]}` | `[-2048, +2047]` |
| `3'b010` | `IMM_B` | B-type | `{{20{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0}` | `[-4096, +4094]` (bước 2) |
| `3'b011` | `IMM_U` | U-type | `{inst[31:12], 12'b0}` | 20 bit cao, 12 bit thấp = 0 |
| `3'b100` | `IMM_J` | J-type | `{{12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0}` | `[-1048576, +1048574]` (bước 2) |
| `3'b101` – `3'b111` | Reserved | — | `32'd0` | Không dùng (tránh tạo latch) |

### 4.2. Chi tiết kỹ thuật

- Mạch tổ hợp thuần tuý (`always @(*)`), không dùng `clk` hay `rst_n`.
- **Sign-extension:** Bit dấu luôn nằm ở `inst[31]` trong cả I, S, B, J format (thiết kế đặc trưng của RISC-V giúp phần cứng mở rộng dấu dùng chung một bit `inst[31]`).
- **Bit 0 của B-type và J-type:** Luôn được điền cứng là `1'b0` vì offset nhảy trong RISC-V là bội số của 2 byte (hỗ trợ cả lệnh nén 16-bit sau này).
- **Lệnh `slli` / `srli` / `srai`:** Dùng chung `IMM_I`, ALU sẽ tự chỉ lấy 5 bit thấp `imm[4:0]` (`shamt`) để dịch bit.

---

## 5. Trường hợp đặc biệt / Edge cases

1. **Immediate âm ở các format I, S, B, J (`inst[31] == 1`):**
   - Toàn bộ các bit cao mở rộng dấu phải được điền `1` (ví dụ `addi x15, x1, -50` → `0xFFFF_FFCE`).
2. **Thứ tự bit bị đảo ở B-type và J-type:**
   - B-type: `inst[7]` là `imm[11]`, không phải `imm[0]` như S-type.
   - J-type: `inst[19:12]` là `imm[19:12]`, `inst[20]` là `imm[11]`, `inst[30:21]` là `imm[10:1]`.
3. **U-type (`lui` / `auipc`) với bit 31 = 1:**
   - Không sign-extend xuống thấp mà giữ nguyên 20 bit cao `inst[31:12]` và điền `12'b0` ở 12 bit thấp (ví dụ `lui x10, 0xDEADB` → `0xDEADB000`).
4. **Mã `imm_sel` không hợp lệ (`3'b101`..`3'b111`):**
   - Nhánh `default` trả về `32'd0`, không infer latch.

---

## 6. Testbench Plan (`tb_imm_gen.v`)

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | **`IMM_I` (I-type)** | Số dương (`+8` từ `lw x14, 8(x2)`), số âm (`-50` từ `addi x15, x1, -50`), giá trị biên `+2047` và `-2048` |
| 2 | **`IMM_S` (S-type)** | Số dương (`+8` từ `sw x14, 8(x2)`), số âm (`-16`), giá trị biên `+2047` và `-2048` |
| 3 | **`IMM_B` (B-type)** | Offset dương (`+16` từ `beq x19, x10, 16`), offset âm (`-8` từ `beq x3, x0, -8`), kiểm tra bit `inst[7]` (imm[11]) |
| 4 | **`IMM_U` (U-type)** | `lui x10, 0x87654` → `0x8765_4000`; `lui x10, 0xDEADB` → `0xDEAD_B000` |
| 5 | **`IMM_J` (J-type)** | Offset dương (`+20`), offset âm (`-12`), kiểm tra đúng vị trí bit `imm[20|10:1|11|19:12]` |
| 6 | **Reserved** | `imm_sel = 3'b101..3'b111` → phải trả về `32'd0` |
