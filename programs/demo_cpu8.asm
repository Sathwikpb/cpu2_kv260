; Accu-8 demonstration program
; Calculate 1 + 2 + ... + 10 = 55 (0x37).
;
; RAM[0xF0] = running sum
; RAM[0xF1] = countdown value

        LDI 0
        STA 0xF0

        LDI 10
        STA 0xF1

loop:
        LDA 0xF0
        ADD 0xF1
        STA 0xF0

        LDA 0xF1
        SUI 1
        STA 0xF1
        JNZ loop

        LDA 0xF0
        OUT
        HLT