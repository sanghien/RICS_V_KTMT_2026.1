# Chuong trinh test 3: Kiem tra toan bo cac lenh RV32I con lai
# (sub, sll, slt, sltu, xor, srl, sra, or, and,
#  slti, sltiu, xori, andi, srli, srai,
#  sb, sh, lb, lbu, lh, lhu,
#  beq, bne, blt, bltu, bgeu, auipc)

main:
    addi  x1,  x0, 10       # 0x00: x1 = 10
    addi  x2,  x0, -3       # 0x04: x2 = -3 (0xFFFFFFFD)
    addi  x3,  x0, 3        # 0x08: x3 = 3

    sub   x4,  x1, x3       # 0x0C: x4  = 7
    sll   x5,  x1, x3       # 0x10: x5  = 80
    slt   x6,  x2, x1       # 0x14: x6  = 1
    sltu  x7,  x2, x1       # 0x18: x7  = 0
    xor   x8,  x1, x3       # 0x1C: x8  = 9
    srl   x9,  x5, x3       # 0x20: x9  = 10
    sra   x10, x2, x3       # 0x24: x10 = -1 (0xFFFFFFFF)
    or    x11, x1, x3       # 0x28: x11 = 11
    and   x12, x1, x3       # 0x2C: x12 = 2

    slti  x13, x2, -5       # 0x30: x13 = 0
    sltiu x14, x2, 10       # 0x34: x14 = 0
    xori  x15, x1, 15       # 0x38: x15 = 5
    andi  x16, x1, 6        # 0x3C: x16 = 2
    srli  x17, x1, 1        # 0x40: x17 = 5
    srai  x18, x2, 1        # 0x44: x18 = -2 (0xFFFFFFFE)

    addi  x19, x0, 0x85     # 0x48: x19 = 0x00000085
    sb    x19, 0(x0)        # 0x4C: DMEM[0][7:0] = 0x85
    addi  x20, x0, -2047    # 0x50: x20 = 0xFFFFF801
    sh    x20, 2(x0)        # 0x54: DMEM[0][31:16] = 0xF801
    lb    x21, 0(x0)        # 0x58: x21 = 0xFFFFFF85
    lbu   x22, 0(x0)        # 0x5C: x22 = 0x00000085
    lh    x23, 2(x0)        # 0x60: x23 = 0xFFFFF801
    lhu   x24, 2(x0)        # 0x64: x24 = 0x0000F801

    addi  x25, x0, 0        # 0x68: pass flag = 0
    beq   x1,  x1, br1      # 0x6C
    jal   x0,  fail         # 0x70
br1:
    bne   x1,  x3, br2      # 0x74
    jal   x0,  fail         # 0x78
br2:
    blt   x2,  x1, br3      # 0x7C
    jal   x0,  fail         # 0x80
br3:
    bltu  x1,  x2, br4      # 0x84
    jal   x0,  fail         # 0x88
br4:
    bgeu  x2,  x1, pass     # 0x8C
    jal   x0,  fail         # 0x90
pass:
    auipc x26, 1            # 0x94: x26 = 0x94 + 0x1000 = 0x1094
    addi  x25, x0, 1        # 0x98: x25 = 1 (all branches passed)
fail:
done:
    jal   x0,  done         # 0x9C: dung tai cho
