# Đặc tả Module: Program Counter (PC)

> **Module:** `pc`
> **File Verilog:** `src/common/pc.v`
> **File Testbench:** `tb/common/tb_pc.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 1.3, 1.4 & 5.1)

---

## 1. Mô tả chức năng

Program Counter (`pc`) là thanh ghi 32-bit lưu **địa chỉ byte của lệnh đang được thực thi** tại chu kỳ hiện tại:
- Tại mỗi cạnh lên xung clock (`posedge clk`), `pc` cập nhật giá trị từ `next_pc` (đầu ra của `PCSel` Mux: `pc + 4` hoặc địa chỉ nhảy từ ALU).
- Khi tín hiệu reset bất đồng bộ tích cực mức thấp (`rst_n == 0`), `pc` được đưa ngay lập tức về địa chỉ khởi tạo `PC_RESET` (mặc định `32'h0000_0000`).

> **Ghi chú mở rộng:** Trong giai đoạn Single-Cycle, `pc` luôn cập nhật ở mọi chu kỳ clock. Khi nâng cấp lên **Pipeline 5 tầng**, module này có thể bổ sung thêm chân `pc_en` (hoặc `stall`) để giữ nguyên `pc` khi gặp load-use hazard.

---

## 2. Tham số (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `ADDR_WIDTH` | `32` | Độ rộng địa chỉ lệnh (bit) |
| `PC_RESET` | `32'h0000_0000` | Địa chỉ PC khi reset |

---

## 3. Bảng Port I/O

| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| `clk` | Input | `1` | Xung clock hệ thống (cập nhật tại cạnh lên) |
| `rst_n` | Input | `1` | Reset bất đồng bộ, tích cực mức thấp (`0` = đặt `pc` về `PC_RESET`) |
| `next_pc` | Input | `ADDR_WIDTH` (32) | Địa chỉ lệnh kế tiếp (từ `PCSel` Mux) |
| `pc` | Output | `ADDR_WIDTH` (32) | Địa chỉ lệnh hiện tại (đưa tới `inst_mem`, bộ cộng `+4`, `ASel` Mux) |

---

## 4. Hành vi logic

```text
always @(posedge clk or negedge rst_n):
    Nếu rst_n == 0 (bất đồng bộ):
        pc <= PC_RESET
    Ngược lại (tại posedge clk):
        pc <= next_pc
```

---

## 5. Trường hợp đặc biệt / Edge cases

1. **Reset bất đồng bộ (`rst_n == 0`):**
   - Ngay khi `rst_n` xuống mức `0`, `pc` phải về `PC_RESET` ngay lập tức mà không cần đợi cạnh lên `clk`.
2. **Thay đổi `next_pc` giữa chu kỳ:**
   - Khi `rst_n == 1`, nếu `next_pc` thay đổi trước cạnh lên `clk`, đầu ra `pc` **không** được phép thay đổi cho đến khi có `posedge clk`.
3. **Nhảy lùi / nhảy tới địa chỉ bất kỳ:**
   - `pc` chỉ đơn giản chốt `next_pc` vào thanh ghi, hỗ trợ nhảy tiến, nhảy lùi hoặc quay vòng địa chỉ (wrap-around).

---

## 6. Testbench Plan (`tb_pc.v`)

| # | Nhóm test | Các case cụ thể |
|---|-----------|-----------------|
| 1 | **Reset bất đồng bộ ban đầu** | Đặt `rst_n = 0` → kiểm tra `pc == 32'h0000_0000` ngay lập tức |
| 2 | **Tăng tuần tự (`PC + 4`)** | Thả `rst_n = 1`, nối `next_pc = pc + 4`, chạy 5 chu kỳ → kiểm tra `0x00, 0x04, 0x08, 0x0C, 0x10` |
| 3 | **Ổn định giữa chu kỳ** | Đổi `next_pc` tại `negedge clk` → kiểm tra `pc` chưa đổi trước `posedge clk` |
| 4 | **Nhảy địa chỉ (Branch/Jump)** | Nạp `next_pc = 32'h0000_1000`, rồi `32'h0000_0020` → kiểm tra `pc` chốt đúng sau `posedge clk` |
| 5 | **Reset bất đồng bộ giữa chừng** | Khi `pc != 0`, kéo `rst_n = 0` tại giữa chu kỳ → kiểm tra `pc` về `32'h0000_0000` ngay lập tức |
