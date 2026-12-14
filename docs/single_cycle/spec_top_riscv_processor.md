# ĐẶC TẢ THIẾT KẾ — BỘ XỬ LÝ RISC-V RV32I SINGLE-CYCLE

> **Phiên bản:** 0.1 (Draft)
> **Ngày tạo:** 29/11/2026
> **Tác giả:** *(điền tên)*
> **Môn học:** ET4040 — Kiến trúc máy tính
> **Tài liệu tham chiếu:** Patterson & Hennessy — Computer Organization and Design, RISC-V Edition; CS 61C UC Berkeley (Garcia & Nikolić)

---

## Mục lục

1. [Tổng quan dự án](#1-tổng-quan-dự-án)
2. [Tập lệnh hỗ trợ (ISA Subset)](#2-tập-lệnh-hỗ-trợ-isa-subset)
3. [Định dạng mã lệnh (Instruction Encoding)](#3-định-dạng-mã-lệnh-instruction-encoding)
4. [Kiến trúc tổng thể — Single-Cycle Datapath](#4-kiến-trúc-tổng-thể--single-cycle-datapath)
5. [Đặc tả các module con](#5-đặc-tả-các-module-con)
6. [Đặc tả tín hiệu điều khiển](#6-đặc-tả-tín-hiệu-điều-khiển)
7. [Kế hoạch kiểm chứng (Verification Plan)](#7-kế-hoạch-kiểm-chứng-verification-plan)
8. [Mở rộng: Pipeline 5 tầng (Placeholder)](#8-mở-rộng-pipeline-5-tầng-placeholder)
9. [Nhật ký thay đổi (Changelog)](#9-nhật-ký-thay-đổi-changelog)

---

## 1. Tổng quan dự án

### 1.1. Mục tiêu

Thiết kế và hiện thực bằng Verilog một bộ xử lý RISC-V 32-bit (RV32I) **single-cycle**, sau đó nâng cấp lên kiến trúc **pipeline 5 tầng** có xử lý hazard (forwarding + stalling).

### 1.2. Phạm vi

| Hạng mục | Giá trị đã chốt |
|----------|-----------------|
| Tập lệnh | RV32I — tất cả trừ nhóm System (ecall, ebreak, fence, csr) |
| Kiến trúc vi xử lý | Giai đoạn 1: Single-cycle · Giai đoạn 2: Pipeline 5 tầng |
| Xử lý hazard (pipeline) | Stalling + Forwarding |
| Mô hình bộ nhớ | Lý tưởng hoá — đọc/ghi trong 1 chu kỳ |
| Số lõi | Single-core |
| Độ rộng dữ liệu | 32-bit |
| Ngôn ngữ thiết kế | Verilog |
| Công cụ mô phỏng | QuestaSim (chính), Verilator (lint + sim lớn), Vivado 24.2 (synthesis nếu cần) |
| Kiểm chứng | Testbench thủ công + so sánh kết quả với RIPES |

### 1.3. Quy ước chung

- **Thứ tự byte:** Little-endian (theo chuẩn RISC-V)
- **Reset:** Bất đồng bộ, tích cực mức thấp (`rst_n`). Khi `rst_n = 0`, các phần tử trạng thái (`PC`, `reg_file`...) được đặt về giá trị khởi tạo ngay lập tức (VD: `PC` về `PC_RESET` mặc định `32'h0000_0000`)
- **Clock:** Cạnh lên (posedge) cho tất cả phần tử trạng thái
- **Thanh ghi x0:** Luôn bằng 0, ghi vào x0 không có hiệu lực
- **Bộ nhớ lệnh (IMEM):** Chỉ đọc (read-only), truy cập bất đồng bộ (combinational read)
- **Bộ nhớ dữ liệu (DMEM):** Đọc bất đồng bộ, ghi đồng bộ (posedge clk)

### 1.4. Tham số hoá (Parameters)

| Tham số | Giá trị mặc định | Mô tả |
|---------|-------------------|-------|
| `DATA_WIDTH` | 32 | Độ rộng dữ liệu (bit) |
| `ADDR_WIDTH` | 32 | Độ rộng địa chỉ (bit) |
| `REG_ADDR_WIDTH` | 5 | Độ rộng địa chỉ thanh ghi (log₂(32)) |
| `IMEM_DEPTH` | 1024 | Số word trong bộ nhớ lệnh |
| `DMEM_DEPTH` | 1024 | Số word trong bộ nhớ dữ liệu |
| `PC_RESET` | `32'h0000_0000` | Địa chỉ PC khi reset |

---

## 2. Tập lệnh hỗ trợ (ISA Subset)

### 2.1. Tổng hợp theo nhóm chức năng

Tổng cộng: **37 lệnh**

#### Nhóm Arithmetic (R-type)

| Lệnh | Cú pháp | Hành vi | opcode | funct3 | funct7 |
|-------|---------|---------|--------|--------|--------|
| ADD | `add rd, rs1, rs2` | rd = rs1 + rs2 | 0110011 | 000 | 0000000 |
| SUB | `sub rd, rs1, rs2` | rd = rs1 - rs2 | 0110011 | 000 | 0100000 |
| SLL | `sll rd, rs1, rs2` | rd = rs1 << rs2[4:0] | 0110011 | 001 | 0000000 |
| SLT | `slt rd, rs1, rs2` | rd = (rs1 <ₛ rs2) ? 1 : 0 | 0110011 | 010 | 0000000 |
| SLTU | `sltu rd, rs1, rs2` | rd = (rs1 <ᵤ rs2) ? 1 : 0 | 0110011 | 011 | 0000000 |
| XOR | `xor rd, rs1, rs2` | rd = rs1 ^ rs2 | 0110011 | 100 | 0000000 |
| SRL | `srl rd, rs1, rs2` | rd = rs1 >>ₗ rs2[4:0] | 0110011 | 101 | 0000000 |
| SRA | `sra rd, rs1, rs2` | rd = rs1 >>ₐ rs2[4:0] | 0110011 | 101 | 0100000 |
| OR | `or rd, rs1, rs2` | rd = rs1 \| rs2 | 0110011 | 110 | 0000000 |
| AND | `and rd, rs1, rs2` | rd = rs1 & rs2 | 0110011 | 111 | 0000000 |

#### Nhóm Arithmetic Immediate (I-type)

| Lệnh | Cú pháp | Hành vi | opcode | funct3 | Ghi chú |
|-------|---------|---------|--------|--------|---------|
| ADDI | `addi rd, rs1, imm` | rd = rs1 + sext(imm) | 0010011 | 000 | |
| SLTI | `slti rd, rs1, imm` | rd = (rs1 <ₛ sext(imm)) ? 1 : 0 | 0010011 | 010 | |
| SLTIU | `sltiu rd, rs1, imm` | rd = (rs1 <ᵤ sext(imm)) ? 1 : 0 | 0010011 | 011 | |
| XORI | `xori rd, rs1, imm` | rd = rs1 ^ sext(imm) | 0010011 | 100 | |
| ORI | `ori rd, rs1, imm` | rd = rs1 \| sext(imm) | 0010011 | 110 | |
| ANDI | `andi rd, rs1, imm` | rd = rs1 & sext(imm) | 0010011 | 111 | |
| SLLI | `slli rd, rs1, shamt` | rd = rs1 << shamt | 0010011 | 001 | funct7=0000000 |
| SRLI | `srli rd, rs1, shamt` | rd = rs1 >>ₗ shamt | 0010011 | 101 | funct7=0000000 |
| SRAI | `srai rd, rs1, shamt` | rd = rs1 >>ₐ shamt | 0010011 | 101 | funct7=0100000 |

#### Nhóm Load (I-type)

| Lệnh | Cú pháp | Hành vi | opcode | funct3 |
|-------|---------|---------|--------|--------|
| LB | `lb rd, imm(rs1)` | rd = sext(Mem[rs1+sext(imm)][7:0]) | 0000011 | 000 |
| LH | `lh rd, imm(rs1)` | rd = sext(Mem[rs1+sext(imm)][15:0]) | 0000011 | 001 |
| LW | `lw rd, imm(rs1)` | rd = Mem[rs1+sext(imm)] | 0000011 | 010 |
| LBU | `lbu rd, imm(rs1)` | rd = zext(Mem[rs1+sext(imm)][7:0]) | 0000011 | 100 |
| LHU | `lhu rd, imm(rs1)` | rd = zext(Mem[rs1+sext(imm)][15:0]) | 0000011 | 101 |

#### Nhóm Store (S-type)

| Lệnh | Cú pháp | Hành vi | opcode | funct3 |
|-------|---------|---------|--------|--------|
| SB | `sb rs2, imm(rs1)` | Mem[rs1+sext(imm)][7:0] = rs2[7:0] | 0100011 | 000 |
| SH | `sh rs2, imm(rs1)` | Mem[rs1+sext(imm)][15:0] = rs2[15:0] | 0100011 | 001 |
| SW | `sw rs2, imm(rs1)` | Mem[rs1+sext(imm)] = rs2 | 0100011 | 010 |

#### Nhóm Branch (B-type)

| Lệnh | Cú pháp | Hành vi | opcode | funct3 |
|-------|---------|---------|--------|--------|
| BEQ | `beq rs1, rs2, offset` | if (rs1 == rs2) PC += sext(offset) | 1100011 | 000 |
| BNE | `bne rs1, rs2, offset` | if (rs1 != rs2) PC += sext(offset) | 1100011 | 001 |
| BLT | `blt rs1, rs2, offset` | if (rs1 <ₛ rs2) PC += sext(offset) | 1100011 | 100 |
| BGE | `bge rs1, rs2, offset` | if (rs1 >=ₛ rs2) PC += sext(offset) | 1100011 | 101 |
| BLTU | `bltu rs1, rs2, offset` | if (rs1 <ᵤ rs2) PC += sext(offset) | 1100011 | 110 |
| BGEU | `bgeu rs1, rs2, offset` | if (rs1 >=ᵤ rs2) PC += sext(offset) | 1100011 | 111 |

#### Nhóm Jump (J-type / I-type)

| Lệnh | Format | Cú pháp | Hành vi | opcode |
|-------|--------|---------|---------|--------|
| JAL | J | `jal rd, offset` | rd = PC+4; PC += sext(offset) | 1101111 |
| JALR | I | `jalr rd, rs1, imm` | rd = PC+4; PC = (rs1+sext(imm)) & ~1 | 1100111 |

#### Nhóm Upper Immediate (U-type)

| Lệnh | Cú pháp | Hành vi | opcode |
|-------|---------|---------|--------|
| LUI | `lui rd, imm` | rd = imm << 12 | 0110111 |
| AUIPC | `auipc rd, imm` | rd = PC + (imm << 12) | 0010111 |

### 2.2. Các lệnh KHÔNG hỗ trợ

| Lệnh | Lý do bỏ qua |
|-------|--------------|
| ECALL | Nhóm System — không cần cho thiết kế cơ bản |
| EBREAK | Nhóm System — không cần cho thiết kế cơ bản |
| FENCE | Nhóm System — chỉ cần cho multi-core / multi-thread |
| CSR* | Nhóm System — không thuộc base integer ISA bắt buộc |

---

## 3. Định dạng mã lệnh (Instruction Encoding)

### 3.1. Sáu định dạng lệnh RV32I

```
Bit:  31       25 24   20 19   15 14  12 11    7 6     0
      ┌─────────┬───────┬───────┬──────┬────────┬───────┐
R:    │ funct7  │  rs2  │  rs1  │funct3│   rd   │opcode │
      ├─────────┴───────┼───────┼──────┼────────┼───────┤
I:    │   imm[11:0]     │  rs1  │funct3│   rd   │opcode │
      ├─────────┬───────┼───────┼──────┼────────┼───────┤
S:    │imm[11:5]│  rs2  │  rs1  │funct3│imm[4:0]│opcode │
      ├─────────┼───────┼───────┼──────┼────────┼───────┤
B:    │imm[12|  │  rs2  │  rs1  │funct3│imm[4:1 │opcode │
      │  10:5]  │       │       │      │  |11]  │       │
      ├─────────┴───────┴───────┼──────┼────────┼───────┤
U:    │       imm[31:12]        │      │   rd   │opcode │
      ├─────────┬───────────────┼──────┼────────┼───────┤
J:    │imm[20|  │  imm[19:12]   │imm   │   rd   │opcode │
      │10:1|11] │               │[11]  │        │       │
      └─────────┴───────────────┴──────┴────────┴───────┘
```

### 3.2. Bảng opcode tổng hợp

| opcode (bin) | opcode (hex) | Loại format | Nhóm lệnh |
|-------------|-------------|-------------|-----------|
| 0110011 | 0x33 | R | R-type arithmetic (add, sub, sll, ...) |
| 0010011 | 0x13 | I | I-type arithmetic (addi, slti, ...) |
| 0000011 | 0x03 | I | Load (lb, lh, lw, lbu, lhu) |
| 0100011 | 0x23 | S | Store (sb, sh, sw) |
| 1100011 | 0x63 | B | Branch (beq, bne, blt, ...) |
| 1101111 | 0x6F | J | JAL |
| 1100111 | 0x67 | I | JALR |
| 0110111 | 0x37 | U | LUI |
| 0010111 | 0x17 | U | AUIPC |

---

## 4. Kiến trúc tổng thể — Single-Cycle Datapath

### 4.1. Sơ đồ khối tổng quan

> **Ghi chú:** Sơ đồ dưới đây mô tả datapath bằng text. Sơ đồ hình ảnh sẽ được vẽ riêng (tham chiếu Chapter 3, Slide 74 & 79 trong slides môn học).

```
                    ┌──────────────────────────────────────────────────────────────┐
                    │                       Control Logic                          │
                    │  Inputs: inst[31:0], BrEq, BrLT                             │
                    │  Outputs: PCSel, ImmSel, RegWEn, BrUn, BSel, ASel,          │
                    │           ALUSel, MemRW, WBSel                              │
                    └────┬───┬───┬───┬───┬───┬───┬───┬───┬────────────────────────┘
                         │   │   │   │   │   │   │   │   │
     ┌───────┐      ┌────▼─┐ │   │   │   │   │   │   │   │
     │  +4   │◄─────│  PC  │ │   │   │   │   │   │   │   │
     │ Adder │      └──┬───┘ │   │   │   │   │   │   │   │
     └───┬───┘         │     │   │   │   │   │   │   │   │
         │        ┌────▼───┐ │   │   │   │   │   │   │   │
  pc+4◄──┤        │  IMEM  │ │   │   │   │   │   │   │   │
         │        └────┬───┘ │   │   │   │   │   │   │   │
         │        inst[31:0] │   │   │   │   │   │   │   │
         │             │     │   │   │   │   │   │   │   │
         │    ┌────────┴─────┴───┘   │   │   │   │   │   │
         │    │                      │   │   │   │   │   │
         │    ▼                      │   │   │   │   │   │
         │  ┌──────────┐    ┌────────▼─┐ │   │   │   │   │
         │  │ Reg File │    │ Imm Gen  │ │   │   │   │   │
         │  │ (32x32)  │    └────┬─────┘ │   │   │   │   │
         │  └──┬───┬───┘         │       │   │   │   │   │
         │     │   │        Imm[31:0]    │   │   │   │   │
         │  DataA DataB          │       │   │   │   │   │
         │     │   │             │       │   │   │   │   │
         │     │   ├──────┐     │       │   │   │   │   │
         │     │   │ Branch│     │       │   │   │   │   │
         │     │   │ Comp  │─────────────┘   │   │   │   │
         │     │   │       │  BrEq,BrLT      │   │   │   │
         │     │   └──┬────┘                 │   │   │   │
         │     │      │                      │   │   │   │
         │  ┌──▼──┐ ┌─▼──┐                  │   │   │   │
         │  │ASel │ │BSel│◄──────────────────┘   │   │   │
         │  │ MUX │ │MUX │                       │   │   │
         │  └──┬──┘ └─┬──┘                       │   │   │
         │     │      │                          │   │   │
         │  ┌──▼──────▼──┐                       │   │   │
         │  │    ALU     │◄──────────────────────┘   │   │
         │  └──────┬─────┘                           │   │
         │         │ alu_result                      │   │
         │    ┌────▼────┐                            │   │
         │    │  DMEM   │◄───────────────────────────┘   │
         │    └────┬────┘                                │
         │         │ mem_data                            │
         │    ┌────▼────┐                                │
         │    │  WBSel  │◄───────────────────────────────┘
         │    │   MUX   │
         │    └────┬────┘
         │         │ wb_data ──► Reg File (DataD)
         │         │
    ┌────▼────┐    │
    │  PCSel  │    │
    │   MUX   │    │
    └────┬────┘    │
         │        │
         ▼        │
      next_pc ───► PC
```

### 4.2. Luồng dữ liệu theo nhóm lệnh

#### R-type (add, sub, and, or, xor, sll, srl, sra, slt, sltu)
```
IF: inst = IMEM[PC]
ID: DataA = Reg[rs1], DataB = Reg[rs2]
EX: alu = DataA (op) DataB          ← ASel=0, BSel=0
MEM: không dùng                     ← MemRW=Read
WB: Reg[rd] = alu                   ← WBSel=1, RegWEn=1
PC: PC = PC + 4                     ← PCSel=pc+4
```

#### I-type Arithmetic (addi, slti, andi, ori, xori, slli, srli, srai)
```
IF: inst = IMEM[PC]
ID: DataA = Reg[rs1], Imm = sext(imm[11:0])
EX: alu = DataA (op) Imm            ← ASel=0, BSel=1
MEM: không dùng                     ← MemRW=Read
WB: Reg[rd] = alu                   ← WBSel=1, RegWEn=1
PC: PC = PC + 4                     ← PCSel=pc+4
```

#### Load (lw, lh, lb, lhu, lbu)
```
IF: inst = IMEM[PC]
ID: DataA = Reg[rs1], Imm = sext(imm[11:0])
EX: alu = DataA + Imm (địa chỉ)    ← ASel=0, BSel=1, ALUSel=Add
MEM: mem = DMEM[alu]                ← MemRW=Read
WB: Reg[rd] = mem (xử lý sign/zero-extend theo funct3) ← WBSel=0, RegWEn=1
PC: PC = PC + 4                     ← PCSel=pc+4
```

#### Store (sw, sh, sb)
```
IF: inst = IMEM[PC]
ID: DataA = Reg[rs1], DataB = Reg[rs2], Imm = sext({imm[11:5], imm[4:0]})
EX: alu = DataA + Imm (địa chỉ)    ← ASel=0, BSel=1, ALUSel=Add
MEM: DMEM[alu] = DataB (trích byte/half/word theo funct3) ← MemRW=Write
WB: không ghi thanh ghi             ← RegWEn=0
PC: PC = PC + 4                     ← PCSel=pc+4
```

#### Branch (beq, bne, blt, bge, bltu, bgeu)
```
IF: inst = IMEM[PC]
ID: DataA = Reg[rs1], DataB = Reg[rs2]
     Branch Comp: BrEq = (DataA == DataB), BrLT = (DataA < DataB)
EX: alu = PC + Imm (địa chỉ đích)  ← ASel=1, BSel=1, ALUSel=Add
MEM: không dùng                     ← MemRW=Read
WB: không ghi thanh ghi             ← RegWEn=0
PC: nếu điều kiện đúng → PC = alu, sai → PC = PC+4 ← PCSel=taken/not-taken
```

#### JAL (J-type)
```
IF: inst = IMEM[PC]
ID: Imm = sext({imm[20:1], 1'b0})
EX: alu = PC + Imm                  ← ASel=1, BSel=1, ALUSel=Add
MEM: không dùng                     ← MemRW=Read
WB: Reg[rd] = PC + 4                ← WBSel=2, RegWEn=1
PC: PC = alu                        ← PCSel=taken
```

#### JALR (I-type)
```
IF: inst = IMEM[PC]
ID: DataA = Reg[rs1], Imm = sext(imm[11:0])
EX: alu = (DataA + Imm) & ~1        ← ASel=0, BSel=1, ALUSel=Add
MEM: không dùng                     ← MemRW=Read
WB: Reg[rd] = PC + 4                ← WBSel=2, RegWEn=1
PC: PC = alu                        ← PCSel=taken
```

#### LUI (U-type)
```
IF: inst = IMEM[PC]
ID: Imm = {imm[31:12], 12'b0}
EX: alu = 0 + Imm                   ← ASel=0 (thực tế pass-through), BSel=1, ALUSel=B (copy B)
MEM: không dùng                     ← MemRW=Read
WB: Reg[rd] = alu                   ← WBSel=1, RegWEn=1
PC: PC = PC + 4                     ← PCSel=pc+4
```

#### AUIPC (U-type)
```
IF: inst = IMEM[PC]
ID: Imm = {imm[31:12], 12'b0}
EX: alu = PC + Imm                  ← ASel=1, BSel=1, ALUSel=Add
MEM: không dùng                     ← MemRW=Read
WB: Reg[rd] = alu                   ← WBSel=1, RegWEn=1
PC: PC = PC + 4                     ← PCSel=pc+4
```

---

## 5. Đặc tả các module con

> **Quy ước:** Mỗi module sẽ có file spec riêng (`spec_<tên_module>.md`) trong cùng thư mục `docs/`. File spec chi tiết gồm: mô tả chức năng, bảng port I/O, hành vi logic, sơ đồ, và testbench plan.
>
> Bảng dưới đây liệt kê các module và trạng thái spec.

| # | Module | File Verilog | File Spec | Trạng thái |
|---|--------|-------------|-----------|-----------|
| 5.1 | Program Counter (PC) | `src/common/pc.v` | `docs/common/spec_pc.md` | ✅ Đã verify (PASS) |
| 5.2 | Instruction Memory (IMEM) | `src/common/inst_mem.v` | `docs/common/spec_inst_mem.md` | ✅ Đã verify (PASS) |
| 5.3 | Register File | `src/common/reg_file.v` | `docs/common/spec_reg_file.md` | ✅ Đã verify (PASS) |
| 5.4 | ALU | `src/common/alu.v` | `docs/common/spec_alu.md` | ✅ Đã verify (PASS) |
| 5.5 | Immediate Generator | `src/common/imm_gen.v` | `docs/common/spec_imm_gen.md` | ✅ Đã verify (PASS) |
| 5.6 | Branch Comparator | `src/common/branch_comp.v` | `docs/common/spec_branch_comp.md` | ✅ Đã verify (PASS) |
| 5.7 | Data Memory (DMEM) | `src/common/data_mem.v` | `docs/common/spec_data_mem.md` | ✅ Đã verify (PASS) |
| 5.8 | Control Unit | `src/common/control_unit.v` | `docs/common/spec_control_unit.md` | ✅ Đã verify (PASS) |
| 5.9 | Top-level Processor | `src/single_cycle/riscv_top.v` | (file này) | ✅ Đã verify (PASS) |

### 5.x. Template — Cấu trúc spec cho mỗi module

Mỗi file spec module con sẽ theo cấu trúc sau:

```markdown
# Đặc tả Module: <Tên Module>

## 1. Mô tả chức năng
(Mô tả ngắn gọn module này làm gì)

## 2. Bảng Port I/O
| Tên port | Hướng | Độ rộng (bit) | Mô tả |
|----------|-------|---------------|-------|
| ...      | ...   | ...           | ...   |

## 3. Hành vi logic
(Mô tả chi tiết hoạt động, bao gồm RTL-level behavior)

## 4. Trường hợp đặc biệt / Edge case
(Liệt kê các trường hợp cần lưu ý)

## 5. Testbench Plan
(Các test case cần kiểm tra)
```

---

## 6. Đặc tả tín hiệu điều khiển

### 6.1. Danh sách tín hiệu điều khiển

> **Tên tín hiệu tuân theo đúng slides môn học (CS 61C style).**

| Tín hiệu | Độ rộng | Hướng | Mô tả |
|-----------|---------|-------|-------|
| `PCSel` | 1 | Control → PC Mux | Chọn next PC: `0` = pc+4, `1` = alu (taken) |
| `ImmSel` | 3 | Control → ImmGen | Chọn loại immediate: I / S / B / U / J |
| `RegWEn` | 1 | Control → RegFile | Cho phép ghi vào register file: `0` = không, `1` = ghi |
| `BrUn` | 1 | Control → BrComp | Chọn so sánh unsigned cho branch: `0` = signed, `1` = unsigned |
| `BrEq` | 1 | BrComp → Control | Kết quả: rs1 == rs2 |
| `BrLT` | 1 | BrComp → Control | Kết quả: rs1 < rs2 |
| `BSel` | 1 | Control → B-Mux | Chọn input B của ALU: `0` = Reg[rs2], `1` = Imm |
| `ASel` | 1 | Control → A-Mux | Chọn input A của ALU: `0` = Reg[rs1], `1` = PC |
| `ALUSel` | 4 | Control → ALU | Chọn phép toán ALU (xem bảng 6.3) |
| `MemRW` | 1 | Control → DMEM | Điều khiển bộ nhớ dữ liệu: `0` = Read, `1` = Write |
| `WBSel` | 2 | Control → WB-Mux | Chọn dữ liệu ghi lại register: `0` = mem, `1` = alu, `2` = pc+4 |

### 6.2. Bảng chân lý Main Control (theo opcode)

| Lệnh | opcode | PCSel | ImmSel | RegWEn | BrUn | BSel | ASel | ALUSel | MemRW | WBSel |
|-------|--------|-------|--------|--------|------|------|------|--------|-------|-------|
| **R-type** | 0110011 | 0 | * | 1 | * | 0 | 0 | funct | 0 | 1 |
| **I-arith** | 0010011 | 0 | I | 1 | * | 1 | 0 | funct | 0 | 1 |
| **Load** | 0000011 | 0 | I | 1 | * | 1 | 0 | Add | 0 | 0 |
| **Store** | 0100011 | 0 | S | 0 | * | 1 | 0 | Add | 1 | * |
| **Branch** | 1100011 | ? | B | 0 | funct3 | 1 | 1 | Add | 0 | * |
| **JAL** | 1101111 | 1 | J | 1 | * | 1 | 1 | Add | 0 | 2 |
| **JALR** | 1100111 | 1 | I | 1 | * | 1 | 0 | Add | 0 | 2 |
| **LUI** | 0110111 | 0 | U | 1 | * | 1 | 0 | B-pass | 0 | 1 |
| **AUIPC** | 0010111 | 0 | U | 1 | * | 1 | 1 | Add | 0 | 1 |

> **Ghi chú:**
> - `*` = don't care
> - `?` = phụ thuộc BrEq/BrLT (kết quả từ Branch Comparator)
> - `funct` = phụ thuộc funct3 + funct7 (decode bởi ALU Control)
> - `B-pass` = ALU chỉ pass-through giá trị input B (immediate) ra output

### 6.3. Bảng ALUSel — Mã phép toán ALU

| ALUSel [3:0] | Phép toán | Mô tả |
|-------------|-----------|-------|
| 0000 | ADD | Cộng |
| 0001 | SUB | Trừ |
| 0010 | SLL | Dịch trái logic |
| 0011 | SLT | So sánh nhỏ hơn (signed) |
| 0100 | SLTU | So sánh nhỏ hơn (unsigned) |
| 0101 | XOR | XOR |
| 0110 | SRL | Dịch phải logic |
| 0111 | SRA | Dịch phải số học |
| 1000 | OR | OR |
| 1001 | AND | AND |
| 1010 | B-pass | Copy input B ra output (dùng cho LUI) |

### 6.4. ImmSel — Mã chọn loại Immediate

| ImmSel [2:0] | Loại | Bit trích từ instruction |
|-------------|------|-------------------------|
| 000 | I-type | `{inst[31] sign-ext, inst[30:20]}` |
| 001 | S-type | `{inst[31] sign-ext, inst[30:25], inst[11:7]}` |
| 010 | B-type | `{inst[31] sign-ext, inst[7], inst[30:25], inst[11:8], 1'b0}` |
| 011 | U-type | `{inst[31:12], 12'b0}` |
| 100 | J-type | `{inst[31] sign-ext, inst[19:12], inst[20], inst[30:21], 1'b0}` |

### 6.5. Bảng PCSel cho Branch (chi tiết)

| Lệnh | funct3 | Điều kiện nhảy | PCSel |
|-------|--------|---------------|-------|
| BEQ | 000 | BrEq == 1 | taken |
| BNE | 001 | BrEq == 0 | taken |
| BLT | 100 | BrLT == 1 | taken |
| BGE | 101 | BrLT == 0 | taken |
| BLTU | 110 | BrLT == 1 (với BrUn=1) | taken |
| BGEU | 111 | BrLT == 0 (với BrUn=1) | taken |

---

## 7. Kế hoạch kiểm chứng (Verification Plan)

### 7.1. Chiến lược tổng thể

```
Mức 1: Unit test     — Testbench riêng cho TỪNG module
Mức 2: Integration   — Testbench cho top-level, chạy từng lệnh riêng lẻ
Mức 3: Program test  — Chạy chương trình assembly hoàn chỉnh
Mức 4: Cross-check   — So sánh trạng thái register file với RIPES
```

### 7.2. Unit Test — Từng module

| Module | Test case chính |
|--------|----------------|
| PC | Reset về PC_RESET, tăng +4 mỗi chu kỳ, nhảy tới địa chỉ mới |
| IMEM | Đọc đúng instruction tại các địa chỉ khác nhau |
| RegFile | Ghi/đọc tất cả 32 thanh ghi, x0 luôn = 0, đọc cùng chu kỳ ghi |
| ALU | Tất cả 11 phép toán, bao gồm edge case (overflow, shift max) |
| ImmGen | Tất cả 5 loại immediate, sign-extension đúng |
| BrComp | Signed/unsigned, equal, less-than, edge case (0 vs MAX, negative) |
| DMEM | Ghi/đọc word, halfword, byte; alignment |
| Control | Mỗi loại lệnh → đúng tổ hợp tín hiệu điều khiển |

### 7.3. Program Test — Chương trình assembly

| # | Chương trình | Mục đích test |
|---|-------------|---------------|
| 1 | Tính tổng 1 → N | R-type + I-type + Branch + Jump |
| 2 | Fibonacci | Load + Store + Branch loop |
| 3 | Bubble Sort | Load + Store + nested loop + Branch |
| 4 | Factorial (đệ quy) | JAL + JALR + Stack (SP) |
| 5 | LUI + AUIPC test | Tạo hằng số 32-bit, PC-relative addressing |

### 7.4. Cross-check với RIPES

Quy trình:
1. Viết chương trình assembly
2. Chạy trên RIPES → ghi lại trạng thái register file + memory cuối cùng
3. Chạy trên Verilog simulation → dump register file + memory
4. So sánh tự động bằng script

---

## 8. Mở rộng: Pipeline 5 tầng

> **Xem đặc tả chi tiết tại:** [spec_pipeline.md](../pipeline/spec_pipeline.md)

### 8.1. Tóm tắt kiến trúc

- 5 tầng: `IF → ID → EX → MEM → WB` (`riscv_pipeline_top.v`, giữ nguyên `riscv_top.v` của Single-Cycle)
- Thanh ghi tầng: `IF/ID`, `ID/EX`, `EX/MEM`, `MEM/WB`
- Structural hazard (RegFile): ghi ở nửa chu kỳ đầu (`negedge clk`), đọc ở nửa chu kỳ sau
- Data hazard: `forwarding_unit.v` (EX/MEM & MEM/WB) + `hazard_unit.v` (Load-Use stall 1 chu kỳ)
- Control hazard: giải quyết tại EX, flush `IF/ID` và `ID/EX` khi nhảy (`PCSel = 1`)

### 8.2. Trạng thái

📝 Đã viết spec ([spec_pipeline.md](../pipeline/spec_pipeline.md)) — chuẩn bị code `forwarding_unit`, `hazard_unit`, và `riscv_pipeline_top`.

---

## 9. Nhật ký thay đổi (Changelog)

| Ngày | Phiên bản | Thay đổi |
|------|-----------|----------|
| 29/11/2026 | 0.1 | Tạo spec top-level ban đầu: ISA, datapath, control signals, verification plan |
| | | *(Các thay đổi tiếp theo sẽ được ghi ở đây)* |
