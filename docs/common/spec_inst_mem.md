# Đặc tả Module: Instruction Memory (IMEM)

> **Module:** `inst_mem`
> **File Verilog:** `src/common/inst_mem.v`
> **File Testbench:** `tb/common/tb_inst_mem.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 1.3, 1.4 & 5.2)

---

## 1. Mô tả chức năng

Instruction Memory (`inst_mem`) là bộ nhớ **chỉ đọc (ROM)** lưu trữ mã máy 32-bit của chương trình RISC-V:
- Nhận địa chỉ byte `addr` từ `pc` và xuất ra mã lệnh 32-bit `inst` theo cơ chế **đọc bất đồng bộ (combinational read)**.
- Hỗ trợ nạp sẵn mã máy từ file `.hex` thông qua tham số `INIT_FILE` và hàm `$readmemh` để dễ dàng chạy các chương trình assembly hoặc đối chiếu với **RIPES**.

---

## 2. Tham số (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `ADDR_WIDTH` | `32` | Độ rộng bus địa chỉ (bit) |
| `DATA_WIDTH` | `32` | Độ rộng mỗi lệnh (bit) |
| `IMEM_DEPTH` | `1024` | Số lượng word 32-bit (1024 word = 4 KB) |
| `INIT_FILE` | `""` | Đường dẫn file `.hex` nạp chương trình (bỏ trống nếu không nạp) |

---

## 3. Bảng Port I/O

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `addr` | Input | `ADDR_WIDTH` (32) | Địa chỉ byte của lệnh cần đọc (nối từ `pc`) |
| `inst` | Output | `DATA_WIDTH` (32) | Mã lệnh 32-bit đọc được (`inst[31:0]`) |

---

## 4. Hành vi logic

### 4.1. Ánh xạ địa chỉ Byte → Word

Trong RISC-V, `pc` tăng theo **byte** (`0x00`, `0x04`, `0x08`, ...), trong khi mỗi ô nhớ của `inst_mem` lưu **1 word (4 byte)**. Do đó chỉ số word được lấy bằng cách bỏ 2 bit thấp (`addr[1:0]`):

```text
word_addr = addr[ADDR_WIDTH-1 : 2]
```

### 4.2. Đọc lệnh (Combinational) & Khởi tạo

```text
Khởi tạo (initial):
    1. Điền toàn bộ mem[0 .. IMEM_DEPTH-1] bằng lệnh NOP (32'h0000_0013 = addi x0, x0, 0)
    2. Nếu INIT_FILE != "": gọi $readmemh(INIT_FILE, mem)

Đọc (combinational):
    Nếu word_addr < IMEM_DEPTH:
        inst = mem[word_addr]
    Ngược lại:
        inst = 32'h0000_0013 (NOP)
```

---

## 5. Trường hợp đặc biệt / Edge cases

1. **Địa chỉ vượt quá dung lượng (`word_addr >= IMEM_DEPTH`):**
   - Trả về lệnh `NOP` (`32'h0000_0013`) thay vì giá trị rác `xxxxxxxx`, tránh làm CPU chạy sai khi PC vượt vùng nhớ chương trình.
2. **Địa chỉ không chia hết cho 4 (misaligned, ví dụ `0x05`, `0x06`, `0x07`):**
   - Do bỏ qua `addr[1:0]`, các địa chỉ này vẫn ánh xạ về cùng word tại `0x04`.
3. **Ô nhớ chưa được nạp lệnh:**
   - Mặc định chứa `NOP` (`32'h0000_0013`) nhờ bước khởi tạo `initial`, đảm bảo sạch sẽ khi mô phỏng.

---

## 6. Testbench Plan (`tb_inst_mem.v`)

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | **Đọc tuần tự từ file hex** | Nạp file hex mẫu qua `INIT_FILE`, đọc lần lượt các địa chỉ `0x00, 0x04, 0x08, 0x0C` → khớp đúng mã lệnh |
| 2 | **Vùng nhớ chưa ghi (mặc định NOP)** | Đọc địa chỉ hợp lệ chưa nạp code (vd `0x0000_0100`) → phải trả về `32'h0000_0013` |
| 3 | **Địa chỉ biên cuối cùng** | Nạp & đọc tại ô cuối `(IMEM_DEPTH - 1) * 4` (`0x0000_0FFC`) → đọc đúng |
| 4 | **Vượt biên bộ nhớ** | Đọc tại `IMEM_DEPTH * 4` (`0x0000_1000`) và `32'hFFFF_FFFC` → phải trả về `NOP` (`32'h0000_0013`) |
| 5 | **Kiểm tra word-alignment** | Đọc `0x05, 0x06, 0x07` → phải cho cùng kết quả với `0x04` |
