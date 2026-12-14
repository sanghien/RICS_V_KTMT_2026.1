# RISC-V RV32I Processor

Đồ án môn **Kiến trúc máy tính (ET4040)**: Thiết kế và hiện thực bộ xử lý RISC-V 32-bit (**RV32I**) bằng ngôn ngữ mô tả phần cứng **Verilog** với hai kiến trúc **Single-Cycle** và **Pipeline 5 tầng**.

---

## 🎯 Mục tiêu & Phạm vi

| Hạng mục | Chi tiết |
|---|---|
| **Tập lệnh (ISA)** | **RV32I** (37 lệnh — không bao gồm nhóm System: `ecall`, `ebreak`, `fence`, `csr`) |
| **Kiến trúc** | Giai đoạn 1: **Single-Cycle** · Giai đoạn 2: **Pipeline 5 tầng** (Stalling + Forwarding) |
| **Số lõi** | Single-core, 32-bit |
| **Reset** | Bất đồng bộ, tích cực mức thấp (`rst_n`) |
| **Bộ nhớ** | Lý tưởng hoá (truy cập 1 chu kỳ), tách riêng `inst_mem` và `data_mem` |
| **Ngôn ngữ thiết kế** | Verilog-2001 |

---

## 🛠️ Công cụ sử dụng

- **Mô phỏng chính:** QuestaSim (`make sim MOD=<module>`, `make wave MOD=<module>`)
- **Lint & mô phỏng nhanh:** Verilator (`make lint` trên Ubuntu)
- **Tổng hợp (Synthesis):** Vivado 24.2 *(nếu cần)*
- **Kiểm chứng & đối chiếu:** Testbench tự kiểm tra + đối chiếu kết quả với **RIPES**

---

## 📁 Cấu trúc thư mục

```text
RICS_V/
├── docs/
│   ├── common/                     # Đặc tả 8 khối lõi dùng chung
│   ├── single_cycle/               # Đặc tả tổng thể Single-Cycle
│   └── pipeline/                   # Đặc tả kiến trúc Pipeline 5 tầng
├── src/
│   ├── common/                     # 8 khối RTL dùng chung (pc, inst_mem, reg_file, alu, ...)
│   ├── single_cycle/               # Top-level Single-Cycle (riscv_top.v)
│   └── pipeline/                   # Các khối Pipeline (forwarding_unit, hazard_unit, riscv_pipeline_top)
├── tb/
│   ├── common/                     # Unit testbench cho 8 khối lõi
│   ├── programs/                   # Chương trình Assembly (.s) & mã máy (.hex) dùng chung để so sánh
│   ├── single_cycle/               # System testbench cho Single-Cycle (tb_riscv_top.v)
│   └── pipeline/                   # Unit & System testbench cho Pipeline 5 tầng
├── sim/                            # Lưu log (*.log) và waveform (*.wlf) (git ignored)
├── Makefile                        # Tự động tìm testbench & chạy QuestaSim / Verilator (Win & Ubuntu)
├── .gitignore
└── README.md
```

---

## 📋 Tiến độ thiết kế

### 1. Các khối lõi dùng chung (`common`)

| # | Module | Spec | Verilog | Testbench | Trạng thái |
|---|--------|------|---------|-----------|------------|
| 1 | Program Counter (`pc`) | [spec_pc.md](docs/common/spec_pc.md) | [pc.v](src/common/pc.v) | [tb_pc.v](tb/common/tb_pc.v) | ✅ PASS |
| 2 | Instruction Memory (`inst_mem`) | [spec_inst_mem.md](docs/common/spec_inst_mem.md) | [inst_mem.v](src/common/inst_mem.v) | [tb_inst_mem.v](tb/common/tb_inst_mem.v) | ✅ PASS |
| 3 | Register File (`reg_file`) | [spec_reg_file.md](docs/common/spec_reg_file.md) | [reg_file.v](src/common/reg_file.v) | [tb_reg_file.v](tb/common/tb_reg_file.v) | ✅ PASS |
| 4 | ALU (`alu`) | [spec_alu.md](docs/common/spec_alu.md) | [alu.v](src/common/alu.v) | [tb_alu.v](tb/common/tb_alu.v) | ✅ PASS |
| 5 | Immediate Generator (`imm_gen`) | [spec_imm_gen.md](docs/common/spec_imm_gen.md) | [imm_gen.v](src/common/imm_gen.v) | [tb_imm_gen.v](tb/common/tb_imm_gen.v) | ✅ PASS |
| 6 | Branch Comparator (`branch_comp`) | [spec_branch_comp.md](docs/common/spec_branch_comp.md) | [branch_comp.v](src/common/branch_comp.v) | [tb_branch_comp.v](tb/common/tb_branch_comp.v) | ✅ PASS |
| 7 | Data Memory (`data_mem`) | [spec_data_mem.md](docs/common/spec_data_mem.md) | [data_mem.v](src/common/data_mem.v) | [tb_data_mem.v](tb/common/tb_data_mem.v) | ✅ PASS |
| 8 | Control Unit (`control_unit`) | [spec_control_unit.md](docs/common/spec_control_unit.md) | [control_unit.v](src/common/control_unit.v) | [tb_control_unit.v](tb/common/tb_control_unit.v) | ✅ PASS |

### 2. Kiến trúc Single-Cycle (`single_cycle`)

| Module | Spec | Verilog | Testbench | Trạng thái |
|--------|------|---------|-----------|------------|
| Top-level (`riscv_top`) | [spec_top_riscv_processor.md](docs/single_cycle/spec_top_riscv_processor.md) | [riscv_top.v](src/single_cycle/riscv_top.v) | [tb_riscv_top.v](tb/single_cycle/tb_riscv_top.v) | ✅ PASS (3 bài test) |

### 3. Kiến trúc Pipeline 5 tầng (`pipeline`)

| Module | Spec | Verilog | Testbench | Trạng thái |
|--------|------|---------|-----------|------------|
| Tổng thể Pipeline | [spec_pipeline.md](docs/pipeline/spec_pipeline.md) | 🔲 Chưa viết | 🔲 Chưa viết | 📝 Đã viết spec |
| Forwarding Unit (`forwarding_unit`) | [spec_pipeline.md](docs/pipeline/spec_pipeline.md) | 🔲 Chưa viết | 🔲 Chưa viết | 🔲 Chưa viết |
| Hazard Unit (`hazard_unit`) | [spec_pipeline.md](docs/pipeline/spec_pipeline.md) | 🔲 Chưa viết | 🔲 Chưa viết | 🔲 Chưa viết |
| Top-level (`riscv_pipeline_top`) | [spec_pipeline.md](docs/pipeline/spec_pipeline.md) | 🔲 Chưa viết | 🔲 Chưa viết | 🔲 Chưa viết |

---

## 📚 Tài liệu tham chiếu

- David A. Patterson & John L. Hennessy — *Computer Organization and Design, RISC-V Edition*
- UC Berkeley CS 61C — *Great Ideas in Computer Architecture* (Dan Garcia & Bora Nikolić)
