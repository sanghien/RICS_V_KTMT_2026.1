# Đặc tả Module: Register File (RF)

> **Module:** `reg_file`
> **File Verilog:** `src/common/reg_file.v`
> **File Testbench:** `tb/common/tb_reg_file.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 1.3 & 5.3)

---

## 1. Mô tả chức năng

Register File (`reg_file`) là tập thanh ghi đa dụng gồm **32 thanh ghi 32-bit** (`x0` đến `x31`) theo chuẩn kiến trúc RV32I:
- Hỗ trợ **2 cổng đọc bất đồng bộ (combinational read)** để lấy đồng thời giá trị `rs1` (`data_a`) và `rs2` (`data_b`).
- Hỗ trợ **1 cổng ghi đồng bộ (synchronous write)** tại cạnh lên của xung clock (`posedge clk`) khi tín hiệu cho phép ghi `reg_wen = 1`.
- Thanh ghi `x0` được nối cứng với hằng số `0` (`32'h0000_0000`), mọi thao tác ghi vào `x0` đều bị bỏ qua.

---

## 2. Tham số (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `DATA_WIDTH` | `32` | Độ rộng mỗi thanh ghi (bit) |
| `REG_ADDR_WIDTH` | `5` | Độ rộng địa chỉ thanh ghi ($\log_2(32) = 5$) |

---

## 3. Bảng Port I/O

> Tên tín hiệu tương ứng với sơ đồ datapath trong slides môn học (`AddrA`, `AddrB`, `AddrD`, `DataA`, `DataB`, `DataD`, `RegWEn`).

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `clk` | Input | `1` | Xung clock hệ thống (ghi tại cạnh lên) |
| `rst_n` | Input | `1` | Reset bất đồng bộ, tích cực mức thấp (`0` = xoá các thanh ghi về 0) |
| `reg_wen` | Input | `1` | Cho phép ghi (`RegWEn`): `1` = ghi `data_d` vào `addr_d` |
| `addr_a` | Input | `REG_ADDR_WIDTH` (5) | Địa chỉ đọc 1 (`rs1 = inst[19:15]`) |
| `addr_b` | Input | `REG_ADDR_WIDTH` (5) | Địa chỉ đọc 2 (`rs2 = inst[24:20]`) |
| `addr_d` | Input | `REG_ADDR_WIDTH` (5) | Địa chỉ ghi (`rd = inst[11:7]`) |
| `data_d` | Input | `DATA_WIDTH` (32) | Dữ liệu ghi vào thanh ghi đích (từ `WBSel` Mux) |
| `data_a` | Output | `DATA_WIDTH` (32) | Dữ liệu đọc từ `addr_a` (`Reg[rs1]`) |
| `data_b` | Output | `DATA_WIDTH` (32) | Dữ liệu đọc từ `addr_b` (`Reg[rs2]`) |

---

## 4. Hành vi logic

### 4.1. Đọc dữ liệu (Tổ hợp — Combinational)

Không phụ thuộc `clk`, đầu ra cập nhật ngay khi `addr_a`, `addr_b` hoặc nội dung thanh ghi thay đổi:

```text
data_a = (addr_a == 5'd0) ? 32'd0 : regs[addr_a]
data_b = (addr_b == 5'd0) ? 32'd0 : regs[addr_b]
```

### 4.2. Ghi dữ liệu & Reset (Tuần tự — `posedge clk or negedge rst_n`)

```text
Nếu rst_n == 0 (bất đồng bộ):
    Toàn bộ regs[0..31] <= 32'd0
Ngược lại (tại posedge clk), nếu reg_wen == 1 và addr_d != 5'd0:
    regs[addr_d] <= data_d
Ngược lại:
    Giữ nguyên giá trị hiện tại
```

---

## 5. Trường hợp đặc biệt / Edge cases

1. **Thanh ghi `x0` (`addr_d == 5'd0`):**
   - Dù `reg_wen == 1` và `data_d != 0`, sau cạnh lên clock, đọc lại `x0` vẫn phải ra `32'h0000_0000`.
2. **`reg_wen == 0`:**
   - Khi `reg_wen == 0` (ví dụ lệnh `sw`, `beq`), dữ liệu trên `data_d` thay đổi không được làm thay đổi bất kỳ thanh ghi nào tại cạnh lên clock.
3. **Đọc đồng thời cùng một thanh ghi trên cả 2 cổng (`addr_a == addr_b`):**
   - Cả `data_a` và `data_b` đều phải trả về cùng một giá trị chính xác.
4. **Đọc và ghi cùng địa chỉ trong một chu kỳ (`addr_a == addr_d` với `reg_wen == 1`):**
   - Trước cạnh lên clock (trong chu kỳ hiện tại — hành vi single-cycle): `data_a` giữ **giá trị cũ** để thực hiện lệnh hiện tại; sau cạnh lên clock, `data_a` mới phản ánh **giá trị mới** vừa ghi.
5. **Reset bất đồng bộ (`rst_n == 0`):**
   - Có hiệu lực ngay lập tức khi `rst_n` xuống mức `0` (không cần đợi cạnh lên `clk`), đưa toàn bộ 32 thanh ghi `x0..x31` về `0`.

---

## 6. Testbench Plan (`tb_reg_file.v`)

Testbench tự kiểm tra (self-checking) với các nhóm test case:

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | **Reset bất đồng bộ** | Ghi dữ liệu vào vài thanh ghi, kéo `rst_n = 0` (không cần `posedge clk`) → kiểm tra tất cả `x0..x31` đều về `0` ngay lập tức |
| 2 | **Bảo vệ `x0`** | Thử ghi `32'hDEAD_BEEF` vào `x0` với `reg_wen = 1` → đọc lại cả cổng A và cổng B đều phải bằng `0` |
| 3 | **Ghi & Đọc `x1..x31`** | Ghi các giá trị khác nhau vào tất cả 31 thanh ghi `x1..x31`, sau đó đọc kiểm tra đồng thời trên 2 cổng A và B |
| 4 | **Kiểm tra `reg_wen = 0`** | Thử ghi giá trị mới vào `x5` khi `reg_wen = 0` → `x5` phải giữ nguyên giá trị cũ |
| 5 | **Đọc cùng thanh ghi trên 2 cổng** | Đặt `addr_a = addr_b = 5'd10` → kiểm tra `data_a == data_b` |
| 6 | **Đọc/Ghi cùng địa chỉ trong 1 chu kỳ** | Trước `posedge clk`, `data_a` phải là giá trị cũ; ngay sau `posedge clk`, `data_a` phải cập nhật sang giá trị mới |
| 7 | **Randomized** | 200 chu kỳ ghi/đọc ngẫu nhiên đối chiếu với mảng tham chiếu `ref_regs[0:31]` trong testbench |
