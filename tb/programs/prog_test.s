# Chuong trinh test he thong RV32I Single-Cycle
# Co the copy doan assembly nay vao RIPES de chay doi chieu!
#
# Ket qua mong doi khi ket thuc:
#   x1  = 0x00000030 (return address tu jal, 0x30)
#   x2  = 11
#   x3  = 11
#   x11 = 55         (tong 1..10 doc lai tu DMEM[0])
#   x12 = 0x12345678 (lui + ori)
#   x13 = 65         (ket qua goi ham add_ten(55))
#   DMEM[0] = 55

main:
    addi x1,  x0, 0       # 0x00: sum = 0
    addi x2,  x0, 1       # 0x04: i = 1
    addi x3,  x0, 11      # 0x08: limit = 11
loop:
    bge  x2,  x3, after_loop  # 0x0C: if (i >= 11) break
    add  x1,  x1, x2      # 0x10: sum += i
    addi x2,  x2, 1       # 0x14: i++
    jal  x0,  loop        # 0x18: quay lai loop
after_loop:
    sw   x1,  0(x0)       # 0x1C: DMEM[0] = 55
    lw   x11, 0(x0)       # 0x20: x11 = DMEM[0] = 55
    lui  x12, 0x12345     # 0x24: x12 = 0x12345000
    ori  x12, x12, 0x678  # 0x28: x12 = 0x12345678
    jal  x1,  add_ten     # 0x2C: goi ham add_ten, x1 = 0x30
    jal  x0,  done        # 0x30: nhay toi done
add_ten:
    addi x13, x11, 10     # 0x34: x13 = x11 + 10 = 65
    jalr x0,  x1, 0       # 0x38: return
done:
    jal  x0,  done        # 0x3C: dung tai cho
