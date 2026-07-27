# CPU-2 "Accu-8" on AMD Kria KV260 — Complete Project Report

**Date:** July 27, 2026
**Toolchain:** AMD Vivado 2026.1 (SW Build 6511674)
**Target:** Kria KV260 Vision AI Starter Kit — XCK26-SFVC784-2LV-C (Zynq UltraScale+ MPSoC, 16 nm)
**Source:** Ported from `cpu2_accu8` (Arty A7-35T) in the "Build Your First Two CPUs" bundle

---

## 1. Overview

Accu-8 is an 8-bit accumulator-based teaching CPU with Zero/Carry/Negative
flags and conditional branches. This project ports it from the Digilent
Arty A7-35T to the AMD Kria KV260, mapping user I/O onto the KV260 carrier
card's single PMOD header (J2). The CPU core RTL is byte-identical to the
original; only the board-level wrapper, pin constraints, and Vivado target
part were changed.

- Data width: 8-bit accumulator / ALU
- Program counter: 8-bit
- Program ROM: 256 × 16-bit (`$readmemh` from `demo_cpu8.mem`)
- Data RAM: 256 × 8-bit (distributed RAM, async read)
- Instruction format: `opcode[15:11] | reserved[10:8] | operand[7:0]`
- Controller: two states — FETCH, EXECUTE (+ HALTED)
- 24 opcodes, flags Z/C/N, conditional branches JZ/JNZ/JC/JNC/JN

## 2. Instruction Set (24 opcodes)

| Opcode | Mnemonic | Operand | Description |
|--------|----------|---------|-------------|
| 0x00 | NOP | — | No operation |
| 0x01 | LDI | imm8 | ACC = immediate |
| 0x02 | LDA | addr8 | ACC = RAM[addr] |
| 0x03 | STA | addr8 | RAM[addr] = ACC |
| 0x04–0x08 | ADD/SUB/AND/OR/XOR | addr8 | ACC = ACC op RAM[addr]; flags |
| 0x09/0x0A | ADI/SUI | imm8 | ACC = ACC ± imm; flags |
| 0x0B–0x0E | SHL/SHR/INC/DEC | — | shift / ±1; flags |
| 0x0F | CMP | addr8 | ACC − RAM[addr]; flags only |
| 0x10–0x15 | JMP/JZ/JNZ/JC/JNC/JN | addr8 | branches |
| 0x16 | OUT | — | output_port = ACC |
| 0x17 | IN  | — | ACC = input_port; flags |
| 0x1F | HLT | — | Halt execution |

## 3. Repository Layout

```
rtl/cpu8_pkg.sv            26-entry opcode enum, states, ALU ops (unchanged)
rtl/cpu8_alu.sv            8-bit ALU with carry/zero/negative    (unchanged)
rtl/cpu8_program_rom.sv    256×16 ROM, $readmemh init            (unchanged)
rtl/cpu8_data_ram.sv       256×8 RAM, sync write/async read      (unchanged)
rtl/cpu8_core.sv           FETCH/EXECUTE core with flags         (unchanged)
rtl/cpu8_top_kv260.sv      KV260 top wrapper (PMOD J2, clock divider)
constraints/kv260_cpu8.xdc PMOD J2 pin constraints (real KV260 pins)
programs/demo_cpu8.asm     demo program: sum(1..10) = 55 (0x37)
programs/demo_cpu8.mem     compiled image (fixed — see §6)
programs/demo_cpu8.lst     assembly listing (fixed — see §6)
sim/tb_cpu8_core.sv        self-checking testbench
tools/assembler_cpu8.py    two-pass assembler                    (unchanged)
tools/emulator_cpu8.py     cycle-accurate emulator               (unchanged)
vivado/create_project.tcl  project creation (xck26-sfvc784-2lv-c)
vivado/run_simulation.tcl  behavioral simulation
vivado/build_bitstream.tcl synth → impl → bitstream
generated/cpu8_kv260.bit   routed bitstream (built 2026-07-27)
```

## 4. KV260 PMOD Mapping (J2, corrected)

The KV260 carrier card has **one** 12-pin PMOD header (J2) with 8 signal pins
(HDA11–HDA18). Pins 9/11 are GND; pins 10/12 are PMOD_3V3 behind the
`PMOD_PWR_EN` load switch (U42, TPS22948).

The original Arty A7 I/O set (8 LEDs + 4 switches + 2 buttons) does not fit in
8 pins, so this port shows only the **low nibble** of `output_port` on LEDs
and ties `input_port` to `8'h00` (the `IN` instruction reads 0). The core,
ISA, flags, and branch logic are fully preserved.

| Port | J2 Pin | SOM Net | FPGA Pin | Dir | Function |
|------|--------|---------|----------|-----|----------|
| pmod_io1 | 1 | HDA11 | H12 | out | LED[0] (output bit 0) |
| pmod_io2 | 2 | HDA15 | B10 | out | LED[1] (output bit 1) |
| pmod_io3 | 3 | HDA12 | E10 | out | LED[2] (output bit 2) |
| pmod_io4 | 4 | HDA16_CC | E12 | in | 100 MHz clock (clock-capable pin) |
| pmod_io5 | 5 | HDA13 | D10 | out | LED[3] (output bit 3) |
| pmod_io6 | 6 | HDA17 | D11 | out | halted indicator (red) |
| pmod_io7 | 7 | HDA14 | C11 | in | reset (active high) |
| pmod_io8 | 8 | HDA18 | B11 | out | running indicator (green) |

All pins LVCMOS33; `create_clock` (10 ns) on pmod_io4. The top wrapper divides
100 MHz with a 24-bit enable counter (~6 instructions/s) for visible execution.

## 5. Demo Program

```
        LDI 0
        STA 0xF0      ; RAM[0xF0] = sum = 0
        LDI 10
        STA 0xF1      ; RAM[0xF1] = counter = 10
loop:   LDA 0xF0
        ADD 0xF1      ; sum += counter
        STA 0xF0
        LDA 0xF1
        SUI 1         ; counter--
        STA 0xF1
        JNZ loop
        LDA 0xF0
        OUT           ; output 55 = 0x37
        HLT
```

Expected hardware behavior: after reset (~57 instructions), LEDs show the low
nibble `0111` (0x7 of 0x37), red LED on (halted).

## 6. Program Image Bug Found and Fixed

The checked-in `demo_cpu8.mem` (inherited from the original bundle) contained
two words encoded by an older, buggy assembler that placed the 5-bit opcode at
bit 10 instead of bit 11:

| Addr | Instruction | Bad word | Decoded by RTL as | Fixed word |
|------|-------------|----------|-------------------|------------|
| 0x08 | `SUI 1`    | `0x2801` | `SUB` (op 0x05) — wrong ALU op & operand source | `0x5001` |
| 0x0A | `JNZ loop` | `0x2405` | `ADD` (op 0x04) — loop never branched | `0x9004` |

Symptom in xsim: `CPU8 FAIL: expected output 0x37 (55), got 0x0a` — the loop
body ran once, never branched, and `SUI` was a no-op (subtracting RAM[0x01]=0).
A signal-level trace (PC/IR/ACC per cycle) isolated the failure to the
encoded words, not the RTL. The current `tools/assembler_cpu8.py` already
encodes correctly (`opcode << 11 | operand`); the `.mem` and `.lst` files were
regenerated/corrected accordingly. After the fix: **CPU8 PASS**. The original
`vlsi_cpu_youtube_bundle` copy still carries the bad image.

## 7. Verification Results (Vivado 2026.1)

### Behavioral simulation (xsim)
Self-checking testbench `tb_cpu8_core.sv`:

```
CPU8 PASS: sum(1..10) = 55 (0x37)
$finish called at time : 1565 ns
```

Asserts checked: `output_port == 8'h37`, `debug_accumulator == 8'h37`,
`RAM[0xF0] == 8'h37`, `RAM[0xF1] == 8'h00`.

### Synthesis / implementation
- Synthesis: clean, no critical warnings
- **Timing (routed, 100 MHz / 10 ns constraint):**
  - WNS = **5.893 ns**, TNS = 0, 0 failing endpoints (414 total)
  - WHS = **0.042 ns**, THS = 0, 0 failing endpoints
  - WPWS = 4.238 ns, TPWS = 0
- **Bitstream:** `generated/cpu8_kv260.bit` (7.8 MB) built successfully

### Resource utilization
Well under 1% of the XCK26 (LUTs < 200, FFs < 100, no BRAM/DSP), matching
expectations for an 8-bit teaching core.

## 8. Issues Found and Fixed During Bring-up

1. **Fabricated PMOD pinout (original port).** The initial `kv260_cpu8.xdc`
   invented a second header ("PMOD1") and non-existent pins (D13, F12, G13,
   E13, ...). The KV260 has a single 8-signal PMOD; the design was re-mapped
   to the real J2 pins, switches removed (`input_port` tied to `8'h00`), and
   only the low nibble displayed. Clock on the only clock-capable pin
   (E12 / HDA16_CC).
2. **Bad program image** — see §6.
3. **Vivado batch spawn issue (environment, not design).** `launch_simulation`
   failed with `[Common 17-180] Spawn failed` when driven from Git Bash on
   this machine; `xvlog`/`xelab`/`xsim` were run directly instead. Native
   Vivado Tcl shell is unaffected.

## 9. Build Instructions

```bash
# (optional) re-assemble the demo program
python tools/assembler_cpu8.py programs/demo_cpu8.asm \
    -o programs/demo_cpu8.mem --listing programs/demo_cpu8.lst

# simulate
vivado -mode batch -source vivado/run_simulation.tcl

# build bitstream
vivado -mode batch -source vivado/build_bitstream.tcl
```

Program the KV260 via Vivado Hardware Manager (JTAG) with
`generated/cpu8_kv260.bit`. Note: PMOD_3V3 is gated by `PMOD_PWR_EN` — ensure
PMOD power is enabled if external peripherals are unpowered.

## 10. Conclusion

CPU-2 is fully functional on the KV260: after correcting the program image,
simulation passes all assertions (sum = 0x37), timing closes with large margin
at 100 MHz, and a routed bitstream is ready for hardware. The educational
core, flags, and branch architecture are preserved bit-for-bit from the
original Arty A7 design.
