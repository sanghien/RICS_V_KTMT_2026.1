# ĐẶC TẢ THIẾT KẾ — BỘ XỬ LÝ RISC-V RV32I PIPELINE 5 TẦNG

> **Phiên bản:** 0.1 (Draft)
> **Top-level Verilog:** `src/pipeline/riscv_pipeline_top.v`
> **Testbench:** `tb/pipeline/tb_riscv_pipeline_top.v`
> **Tham chiếu:** [spec_top_riscv_processor.md](../single_cycle/spec_top_riscv_processor.md) (Mục 8); Slides Chapter 4 (Pipelining)

---

## 1. Mục tiêu & Nguyên tắc thiết kế

- Nâng cấp bộ xử lý RV32I từ **Single-Cycle** lên **Pipeline 5 tầng** (`IF → ID → EX → MEM → WB`) để tăng thông lượng thực thi lệnh (hướng tới $CPI \approx 1$ khi không có hazard).
- **Không ghi đè bản Single-Cycle:** Giữ nguyên `src/single_cycle/riscv_top.v` và `tb/single_cycle/tb_riscv_top.v` để đối chiếu kết quả thanh ghi, bộ nhớ và so sánh số chu kỳ thực thi giữa 2 kiến trúc.
- **Tái sử dụng tối đa các module đã verify:** Dùng lại trực tiếp các module trong `src/common/` (`alu.v`, `imm_gen.v`, `branch_comp.v`, `inst_mem.v`, `data_mem.v`, `control_unit.v`, `reg_file.v`).

---

## 2. Kiến trúc 5 tầng & Đường ống dữ liệu

```text
  ┌─────┐   IF/ID   ┌─────┐   ID/EX   ┌─────┐   EX/MEM  ┌─────┐   MEM/WB  ┌─────┐
  │ IF  │══════════►│ ID  │══════════►│ EX  │══════════►│ MEM │══════════►│ WB  │
  └─────┘           └─────┘           └─────┘           └─────┘           └─────┘
     ▲                                   │  ▲               │                │
     │         Branch / Jump Target      │  └─── Forward ───┴────────────────┘
     └───────────────────────────────────┘
```

### Nhiệm vụ từng tầng

| Tầng | Thành phần chính | Nhiệm vụ |
|------|------------------|----------|
| **IF** | `PC` (có stall), `+4`, `PCSel` Mux, `inst_mem` | Lấy lệnh 32-bit `inst` từ `inst_mem[PC]`, tính `pc_plus_4` |
| **ID** | `control_unit`, `reg_file` (đọc), `imm_gen` | Giải mã lệnh, đọc `rs1`/`rs2`, mở rộng `imm` |
| **EX** | `Forward` Mux A/B, `ASel`/`BSel` Mux, `branch_comp`, `alu` | Tính toán ALU, so sánh `branch_comp`, quyết định nhảy (`ex_pc_sel`) |
| **MEM** | `data_mem` | Đọc/ghi bộ nhớ dữ liệu cho lệnh Load/Store |
| **WB** | `WBSel` Mux, `reg_file` (ghi) | Chọn kết quả (`mem` / `alu` / `pc+4`) ghi về `reg_file[rd]` |

### Giải quyết Structural Hazard trên Register File
- Áp dụng kỹ thuật **nửa chu kỳ đầu ghi, nửa chu kỳ sau đọc** (theo Chapter 4):
  - Trong `riscv_pipeline_top.v`, `reg_file` nhận xung đảo `~clk` (ghi tại `negedge clk` — nửa chu kỳ đầu) còn các thanh ghi pipeline chốt tại `posedge clk` (nửa chu kỳ sau).
  - Nhờ đó, lệnh ở **WB** ghi xong trước khi lệnh ở **ID** chốt dữ liệu, loại bỏ hoàn toàn structural hazard và hazard khoảng cách 3 lệnh mà không cần thêm mạch bypass WB→ID.

---

## 3. Thanh ghi giữa các tầng (Pipeline Registers)

Tất cả thanh ghi pipeline cập nhật đồng bộ tại `posedge clk` và reset bất đồng bộ mức thấp `rst_n`.

### 3.1. `IF/ID`
| Tín hiệu | Độ rộng | Mô tả | Khi `stall_if = 1` | Khi `flush_if_id = 1` |
|----------|---------|-------|--------------------|-----------------------|
| `if_id_pc` | 32 | Giá trị `PC` của lệnh | Giữ nguyên | `32'd0` |
| `if_id_pc_plus_4` | 32 | Giá trị `PC + 4` | Giữ nguyên | `32'd0` |
| `if_id_inst` | 32 | Mã lệnh 32-bit | Giữ nguyên | `32'h0000_0013` (`NOP`) |

### 3.2. `ID/EX`
| Tín hiệu | Độ rộng | Mô tả | Khi `flush_id_ex = 1` |
|----------|---------|-------|-----------------------|
| Tín hiệu ĐK | — | `reg_wen`, `mem_rw`, `wb_sel[1:0]`, `alu_sel[3:0]`, `a_sel`, `b_sel`, `br_un`, `is_branch`, `is_jal`, `is_jalr`, `is_load` | Tất cả về `0` (bong bóng `NOP`) |
| Dữ liệu | 32 | `pc`, `pc_plus_4`, `rs1_data`, `rs2_data`, `imm` | `32'd0` |
| Địa chỉ/Trường | 5 / 3 | `rs1[4:0]`, `rs2[4:0]`, `rd[4:0]`, `funct3[2:0]` | `0` |

### 3.3. `EX/MEM`
| Tín hiệu | Độ rộng | Mô tả |
|----------|---------|-------|
| Tín hiệu ĐK | — | `reg_wen`, `mem_rw`, `wb_sel[1:0]` |
| Dữ liệu | 32 | `pc_plus_4`, `alu_result`, `rs2_data_fwd` (dữ liệu ghi cho `Store`) |
| Địa chỉ/Trường | 5 / 3 | `rd[4:0]`, `funct3[2:0]` |

### 3.4. `MEM/WB`
| Tín hiệu | Độ rộng | Mô tả |
|----------|---------|-------|
| Tín hiệu ĐK | — | `reg_wen`, `wb_sel[1:0]` |
| Dữ liệu | 32 | `pc_plus_4`, `alu_result`, `mem_read_data` |
| Địa chỉ | 5 | `rd[4:0]` |

---

## 4. Xử lý Data Hazard — `forwarding_unit`

> **Module:** `forwarding_unit` (`src/pipeline/forwarding_unit.v`)

Xử lý phụ thuộc dữ liệu **RAW (Read-After-Write)** tại tầng EX mà không cần stall (trừ trường hợp Load-Use):

### 4.1. Nguồn dữ liệu Forward
- **Từ EX/MEM (`10`):** `ex_mem_fwd_data = (ex_mem_wb_sel == WB_PC4) ? ex_mem_pc_plus_4 : ex_mem_alu_result` *(xử lý đúng cả khi lệnh trước là `jal`/`jalr`)*.
- **Từ MEM/WB (`01`):** `wb_data` (đầu ra của `WBSel` Mux ở tầng WB).
- **Không forward (`00`):** `id_ex_rs1_data` / `id_ex_rs2_data`.

### 4.2. Luật ưu tiên (EX hazard ưu tiên hơn MEM hazard)

```text
// Cho toán hạng A (rs1) — tương tự cho B (rs2):
Nếu (ex_mem_reg_wen && ex_mem_rd != 0 && ex_mem_rd == id_ex_rs1):
    forward_a = 2'b10   // Lấy từ EX/MEM (mới nhất)
Ngược lại nếu (mem_wb_reg_wen && mem_wb_rd != 0 && mem_wb_rd == id_ex_rs1):
    forward_a = 2'b01   // Lấy từ MEM/WB
Ngược lại:
    forward_a = 2'b00   // Lấy từ ID/EX
```

> **Lưu ý:** Dữ liệu sau Forwarding (`fwd_rs1_data`, `fwd_rs2_data`) được đưa vào **cả 3 nơi**:
> 1. `ASel` / `BSel` Mux của ALU.
> 2. `branch_comp` (để lệnh `beq`/`bne` đọc đúng giá trị mới nhất).
> 3. Cổng `rs2_data_fwd` truyền xuống `EX/MEM` (để lệnh `sw` ngay sau `add` ghi đúng dữ liệu mới vào `data_mem`).

---

## 5. Xử lý Load-Use & Control Hazard — `hazard_unit`

> **Module:** `hazard_unit` (`src/pipeline/hazard_unit.v`)

### 5.1. Load-Use Data Hazard (Stall 1 chu kỳ)
Khi lệnh ở tầng **EX** là lệnh **Load** (`id_ex_is_load == 1`) và `id_ex_rd != 0` trùng với `if_id_rs1` hoặc `if_id_rs2` của lệnh ở tầng **ID**:
- `stall_if  = 1` → giữ nguyên `PC` và thanh ghi `IF/ID`.
- `flush_id_ex = 1` → chèn 1 chu kỳ `NOP` vào `ID/EX`.

### 5.2. Control Hazard (Branch / JAL / JALR giải quyết tại tầng EX)
- Tại tầng EX, `branch_comp` và `ex_pc_sel` xác định nhánh có nhảy hay không (`ex_pc_sel = 1` nếu Branch taken, `JAL`, hoặc `JALR`).
- Khi `ex_pc_sel == 1`:
  - `PC` nạp ngay địa chỉ đích nhảy `{alu_result[31:1], 1'b0}`.
  - `flush_if_id = 1` và `flush_id_ex = 1` → xoá 2 lệnh đi sau (đang ở IF và ID) thành `NOP` (penalty = 2 chu kỳ).
  - `stall_if = 0` (để `PC` cập nhật được sang địa chỉ nhảy).

---

## 6. Kế hoạch triển khai & Kiểm chứng

| Bước | Công việc | File |
|------|-----------|------|
| 1 | Code & Unit Test `forwarding_unit` | `src/pipeline/forwarding_unit.v`, `tb/pipeline/tb_forwarding_unit.v` |
| 2 | Code & Unit Test `hazard_unit` | `src/pipeline/hazard_unit.v`, `tb/pipeline/tb_hazard_unit.v` |
| 3 | Ghép `riscv_pipeline_top` | `src/pipeline/riscv_pipeline_top.v` |
| 4 | Chạy lại 3 bài test hệ thống (`tb/programs/prog_*.hex`) + bài test chuyên biệt **Data/Load-Use/Control Hazard** | `tb/pipeline/tb_riscv_pipeline_top.v` |
| 5 | So sánh kết quả & số chu kỳ với `riscv_top` (Single-Cycle) | Log & Waveform |
