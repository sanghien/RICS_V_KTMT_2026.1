# RISC-V RV32I Processor

Đồ án môn **Kiến trúc máy tính (ET4040)**: Thiết kế và hiện thực bộ xử lý RISC-V 32-bit (**RV32I**) bằng ngôn ngữ mô tả phần cứng **Verilog**.

---

## 🎯 Mục tiêu & Phạm vi

| Hạng mục | Chi tiết |
|---|---|
| **Tập lệnh (ISA)** | **RV32I** (37 lệnh — không bao gồm nhóm System: `ecall`, `ebreak`, `fence`, `csr`) |
| **Kiến trúc** | Giai đoạn 1: **Single-Cycle** → Giai đoạn 2: **Pipeline 5 tầng** (Stalling + Forwarding) |
| **Số lõi** | Single-core, 32-bit |
| **Bộ nhớ** | Lý tưởng hoá (truy cập 1 chu kỳ), tách riêng `IMEM` và `DMEM` |
| **Ngôn ngữ thiết kế** | Verilog |

---

## 🛠️ Công cụ sử dụng

- **Mô phỏng chính:** QuestaSim
- **Lint & mô phỏng nhanh:** Verilator
- **Tổng hợp (Synthesis):** Vivado 24.2 *(nếu cần)*
- **Kiểm chứng & đối chiếu:** Testbench tự kiểm tra + đối chiếu kết quả với **RIPES**

---

## 📁 Cấu trúc thư mục

```text
RICS_V/
├── docs/                           # Tài liệu đặc tả (Spec)
│   ├── spec_top_riscv_processor.md # Đặc tả tổng thể bộ xử lý
│   └── spec_alu.md                 # Đặc tả khối ALU
├── src/                            # Mã nguồn Verilog (đang phát triển)
├── tb/                             # Testbench kiểm chứng (đang phát triển)
├── sim/                            # Lưu log (*.log) và waveform (*.wlf) (git ignored)
├── Makefile                        # Chạy mô phỏng QuestaSim / lint Verilator (Win & Ubuntu)
├── .gitignore
└── README.md
```

---

## 📋 Tiến độ thiết kế

| # | Module | Spec | Verilog | Testbench |
|---|--------|------|---------|-----------|
| 1 | Top-level Processor | [spec_top_riscv_processor.md](docs/spec_top_riscv_processor.md) | [riscv_top.v](src/riscv_top.v) | [tb_riscv_top.v](tb/tb_riscv_top.v) |
| 2 | Program Counter (`pc`) | [spec_pc.md](docs/spec_pc.md) | [pc.v](src/pc.v) | [tb_pc.v](tb/tb_pc.v) | 🔲 Chưa viết |
| 3 | Instruction Memory (`inst_mem`) | [spec_inst_mem.md](docs/spec_inst_mem.md) | [inst_mem.v](src/inst_mem.v) | [tb_inst_mem.v](tb/tb_inst_mem.v) | 🔲 Chưa viết |
| 4 | Register File (`reg_file`) | [spec_reg_file.md](docs/spec_reg_file.md) | [reg_file.v](src/reg_file.v) | [tb_reg_file.v](tb/tb_reg_file.v) |
| 5 | ALU (`alu`) | [spec_alu.md](docs/spec_alu.md) | [alu.v](src/alu.v) | [tb_alu.v](tb/tb_alu.v) |
| 6 | Immediate Generator (`imm_gen`) | [spec_imm_gen.md](docs/spec_imm_gen.md) | [imm_gen.v](src/imm_gen.v) | [tb_imm_gen.v](tb/tb_imm_gen.v) | 🔲 Chưa viết |
| 7 | Branch Comparator (`branch_comp`) | [spec_branch_comp.md](docs/spec_branch_comp.md) | [branch_comp.v](src/branch_comp.v) | [tb_branch_comp.v](tb/tb_branch_comp.v) | 🔲 Chưa viết |
| 8 | Data Memory (`data_mem`) | [spec_data_mem.md](docs/spec_data_mem.md) | [data_mem.v](src/data_mem.v) | [tb_data_mem.v](tb/tb_data_mem.v) | 🔲 Chưa viết |
| 9 | Control Unit (`control_unit`) | [spec_control_unit.md](docs/spec_control_unit.md) | [control_unit.v](src/control_unit.v) | [tb_control_unit.v](tb/tb_control_unit.v) | 🔲 Chưa viết |

---

## 📚 Tài liệu tham chiếu

- David A. Patterson & John L. Hennessy — *Computer Organization and Design, RISC-V Edition*
- UC Berkeley CS 61C — *Great Ideas in Computer Architecture* (Dan Garcia & Bora Nikolić)
