# Đặc tả Module: Data Memory (DMEM)

> **Module:** `data_mem`
> **File Verilog:** `src/common/data_mem.v`
> **File Testbench:** `tb/common/tb_data_mem.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 1.3, 1.4, 2.1 & 5.7)

---

## 1. Mô tả chức năng

Data Memory (`data_mem`) là bộ nhớ dữ liệu **đọc/ghi (RAM)** dung lượng 4 KB (1024 word × 32-bit) theo chuẩn **Little-Endian**:
- **Đọc bất đồng bộ (combinational read):** Khi `mem_rw = 0`, xuất ngay dữ liệu ra `data_r` (đã trích xuất đúng byte/halfword/word và mở rộng dấu `sign-extend` hoặc `zero-extend` theo `funct3`).
- **Ghi đồng bộ (synchronous write):** Tại cạnh lên xung clock (`posedge clk`), khi `mem_rw = 1`, ghi byte (`sb`), halfword (`sh`), hoặc word (`sw`) từ `data_w` vào đúng vị trí trong word tại `addr`.
- **Reset bất đồng bộ (`rst_n == 0`):** Đưa toàn bộ ô nhớ về `0` khi mô phỏng.

---

## 2. Tham số (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `ADDR_WIDTH` | `32` | Độ rộng bus địa chỉ (bit) |
| `DATA_WIDTH` | `32` | Độ rộng dữ liệu (bit) |
| `DMEM_DEPTH` | `1024` | Số lượng word 32-bit (1024 word = 4 KB) |

---

## 3. Bảng Port I/O

> Tên tín hiệu tương ứng với sơ đồ datapath trong slides (`addr`, `DataW`, `DataR`, `MemRW`).

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `clk` | Input | `1` | Xung clock hệ thống (ghi tại cạnh lên) |
| `rst_n` | Input | `1` | Reset bất đồng bộ, tích cực mức thấp (`0` = xoá RAM về 0) |
| `mem_rw` | Input | `1` | Điều khiển đọc/ghi (`MemRW`): `0` = Read, `1` = Write |
| `funct3` | Input | `3` | Trường `inst[14:12]` quy định kích thước & dấu (Load/Store) |
| `addr` | Input | `ADDR_WIDTH` (32) | Địa chỉ byte tính từ ALU (`alu_result`) |
| `data_w` | Input | `DATA_WIDTH` (32) | Dữ liệu ghi vào bộ nhớ (`Reg[rs2]`) |
| `data_r` | Output | `DATA_WIDTH` (32) | Dữ liệu đọc ra (đã mở rộng 32-bit, đưa tới `WBSel` Mux) |

---

## 4. Hành vi logic

### 4.1. Ánh xạ địa chỉ Little-Endian

```text
word_addr   = addr[ADDR_WIDTH-1 : 2]   // Chỉ số word (0 .. DMEM_DEPTH-1)
byte_offset = addr[1:0]                // Vị trí byte trong word (0, 1, 2, 3)
```

### 4.2. Đọc dữ liệu (Tổ hợp — Combinational)

Lấy `word_data = ({2'b00, word_addr} < DMEM_DEPTH) ? mem[word_addr] : 32'd0`, sau đó xử lý theo `funct3`:

| `funct3` | Lệnh | Xử lý theo `addr[1:0]` | Mở rộng lên 32-bit |
|----------|------|------------------------|--------------------|
| `3'b000` | `lb` | `00`→`[7:0]`, `01`→`[15:8]`, `10`→`[23:16]`, `11`→`[31:24]` | Sign-extend (bit 7 của byte) |
| `3'b001` | `lh` | `addr[1]==0`→`[15:0]`, `addr[1]==1`→`[31:16]` | Sign-extend (bit 15 của halfword) |
| `3'b010` | `lw` | Toàn bộ `word_data[31:0]` | Không cần |
| `3'b100` | `lbu` | Giống `lb` | Zero-extend (`24'd0`) |
| `3'b101` | `lhu` | Giống `lh` | Zero-extend (`16'd0`) |
| Khác | — | `32'd0` | Tránh tạo latch |

### 4.3. Ghi dữ liệu (Tuần tự — `posedge clk` khi `mem_rw == 1` và địa chỉ hợp lệ)

| `funct3` | Lệnh | Hành vi ghi vào `mem[word_addr]` |
|----------|------|----------------------------------|
| `3'b000` | `sb` | Ghi `data_w[7:0]` vào đúng 1 byte theo `addr[1:0]`, 3 byte còn lại giữ nguyên |
| `3'b001` | `sh` | Ghi `data_w[15:0]` vào `[15:0]` (nếu `addr[1]==0`) hoặc `[31:16]` (nếu `addr[1]==1`) |
| `3'b010` | `sw` | Ghi toàn bộ `data_w[31:0]` |

---

## 5. Trường hợp đặc biệt / Edge cases

1. **Ghi byte (`sb`) / halfword (`sh`) không làm hỏng các byte lân cận:**
   - Ví dụ `mem[0] = 32'h1122_3344`, chạy `sb` ghi `0xAA` vào `addr = 32'd1` → `mem[0]` phải thành `32'h1122_AA44`.
2. **Phân biệt `lb` vs `lbu` và `lh` vs `lhu` khi bit cao = 1:**
   - Byte `0x85`: `lb` → `32'hFFFF_FF85`, `lbu` → `32'h0000_0085`.
   - Halfword `0x8001`: `lh` → `32'hFFFF_8001`, `lhu` → `32'h0000_8001`.
3. **`mem_rw == 0`:**
   - Dữ liệu trên `data_w` thay đổi không được làm thay đổi bộ nhớ khi có `posedge clk`.
4. **Địa chỉ vượt biên (`word_addr >= DMEM_DEPTH`):**
   - Đọc trả về `32'd0`; ghi bị bỏ qua an toàn.

---

## 6. Testbench Plan (`tb_data_mem.v`)

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | **Reset bất đồng bộ** | Kéo `rst_n = 0` → kiểm tra bộ nhớ sạch về `0` |
| 2 | **`sw` & `lw`** | Ghi word `0x1234_5678` tại `0x00`, `0xDEAD_BEEF` tại `0x04` → đọc `lw` kiểm tra |
| 3 | **`sb` ở cả 4 offset (`0..3`)** | Ghi từng byte `0xAA, 0xBB, 0xCC, 0xDD` vào địa chỉ `0x08..0x0B` → đọc `lw` tại `0x08` phải ra `0xDDCC_BBAA` (Little-Endian) |
| 4 | **`sh` ở 2 offset (`0`, `2`)** | Ghi halfword `0x1122` tại `0x0C`, `0x3344` tại `0x0E` → đọc `lw` tại `0x0C` phải ra `0x3344_1122` |
| 5 | **`lb` vs `lbu` và `lh` vs `lhu`** | Đọc byte/halfword có bit dấu = 1 (`0x85`, `0x8001`) kiểm tra sign-extend và zero-extend |
| 6 | **Bảo vệ ghi (`mem_rw = 0`) & vượt biên** | Thử ghi khi `mem_rw = 0` và ghi/đọc ở `0x1000` → bộ nhớ không đổi, đọc ngoài biên trả `0` |
