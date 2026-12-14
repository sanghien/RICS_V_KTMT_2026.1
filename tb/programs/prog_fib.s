# Chuong trinh test 2: Day Fibonacci F(0)..F(10) luu vao DMEM[0..10]
# Co the copy doan assembly nay vao RIPES de doi chieu!
#
# Ket qua mong doi:
#   DMEM[0..10] = 0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55

main:
    addi x1, x0, 0          # 0x00: base = 0
    addi x4, x0, 0          # 0x04: F(0) = 0
    addi x5, x0, 1          # 0x08: F(1) = 1
    sw   x4, 0(x1)          # 0x0C: DMEM[0] = 0
    sw   x5, 4(x1)          # 0x10: DMEM[1] = 1
    addi x2, x0, 2          # 0x14: i = 2
    addi x3, x0, 11         # 0x18: limit = 11
loop:
    bge  x2, x3, done       # 0x1C: if (i >= 11) goto done (0x3C)
    add  x6, x4, x5         # 0x20: next = prev2 + prev1
    slli x7, x2, 2          # 0x24: addr = i * 4
    sw   x6, 0(x7)          # 0x28: DMEM[i] = next
    addi x4, x5, 0          # 0x2C: prev2 = prev1
    addi x5, x6, 0          # 0x30: prev1 = next
    addi x2, x2, 1          # 0x34: i++
    jal  x0, loop           # 0x38: quay lai loop (0x1C)
done:
    jal  x0, done           # 0x3C: dung tai cho
