# CPU-2: Accu-8 (KV260 Edition)

Accu-8 extends the first CPU into a more useful teaching processor, ported to the **AMD Xilinx Kria KV260 Vision AI Starter Kit**.

## Hardware summary

- 8-bit accumulator and ALU
- 8-bit program counter
- 256 x 16-bit instruction ROM
- 256 x 8-bit data RAM
- 16-bit instruction: `opcode[15:11] | reserved[10:8] | operand[7:0]`
- Zero, carry and negative flags
- Conditional branches
- 8-bit input and output ports
- Two controller states: FETCH and EXECUTE

## KV260 I/O Mapping

The KV260 carrier card has a single PMOD header (J2) with 8 signal pins
(HDA11–HDA18). J2 pins 9/11 are GND, pins 10/12 are PMOD_3V3 (gated by
PMOD_PWR_EN). All PMOD I/O is LVCMOS33.

Because only 8 signal pins exist, the original 8-LED + 4-switch I/O set does
not fit: only the low nibble of the output port is shown, and `input_port`
is tied to `8'h00` (the `IN` instruction reads 0).

| CPU Signal      | Port      | J2 Pin | Net       | FPGA Pin | Description                          |
|-----------------|-----------|--------|-----------|----------|--------------------------------------|
| led[0]          | pmod_io1  | 1      | HDA11     | H12      | Output bit 0 (low nibble)            |
| led[1]          | pmod_io2  | 2      | HDA15     | B10      | Output bit 1                         |
| led[2]          | pmod_io3  | 3      | HDA12     | E10      | Output bit 2                         |
| clk             | pmod_io4  | 4      | HDA16_CC  | E12      | Clock input (external 100MHz, CC pin)|
| led[3]          | pmod_io5  | 5      | HDA13     | D10      | Output bit 3                         |
| halted (red)    | pmod_io6  | 6      | HDA17     | D11      | HALT indicator (red when halted)     |
| reset_btn       | pmod_io7  | 7      | HDA14     | C11      | Reset button (active high)           |
| running (green) | pmod_io8  | 8      | HDA18     | B11      | RUN indicator (green when running)   |

> **Note:** The KV260 PS (Processing System) can provide clocks to the PL fabric. For a standalone PL-only design, connect an external clock source to pmod_io4 (the clock-capable HDA16_CC pin) or modify the design to use the Zynq PS clock via the block design.

## Demonstration

The included program calculates `1 + 2 + ... + 10 = 55`, writes `0x37` to the output port and halts.

On the KV260 via the PMOD header:
- `output[3:0]` appears on the four LEDs (low nibble of 0x37 → `0111`).
- pmod_io6 indicates HALT (red); pmod_io8 indicates RUNNING (green).
- `input_port` is tied to `8'h00`; the `IN` instruction reads 0.

## Rebuild the memory file

```bash
python tools/assembler_cpu8.py programs/demo_cpu8.asm \
  -o programs/demo_cpu8.mem \
  --listing programs/demo_cpu8.lst
```

## Run the emulator

```bash
python tools/emulator_cpu8.py programs/demo_cpu8.mem --trace
```

## Vivado

Open `cpu8_kv260.xpr` in Vivado 2026.1 for the GUI project. To recreate the
project file from the checked-in RTL and constraints, run:

```bash
vivado -mode batch -source vivado/create_project.tcl
vivado -mode batch -source vivado/run_simulation.tcl
vivado -mode batch -source vivado/build_bitstream.tcl
