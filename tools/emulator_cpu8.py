#!/usr/bin/env python3
"""Instruction-set emulator for the Accu-8 teaching CPU (KV260 edition)."""

from __future__ import annotations
import argparse
from pathlib import Path

NAMES = {
    0x00:"NOP",0x01:"LDI",0x02:"LDA",0x03:"STA",0x04:"ADD",0x05:"SUB",
    0x06:"AND",0x07:"OR",0x08:"XOR",0x09:"ADI",0x0A:"SUI",0x0B:"SHL",
    0x0C:"SHR",0x0D:"INC",0x0E:"DEC",0x0F:"CMP",0x10:"JMP",0x11:"JZ",
    0x12:"JNZ",0x13:"JC",0x14:"JNC",0x15:"JN",0x16:"OUT",0x17:"IN",0x1F:"HLT"
}


def load_program(path: Path) -> list[int]:
    words = [int(line.strip(), 16) for line in path.read_text().splitlines() if line.strip()]
    return (words + [0] * 256)[:256]


def run(program: list[int], input_port: int = 0, trace: bool = False, limit: int = 1000):
    ram = [0] * 256
    pc = acc = out = 0
    z, c, n = True, False, False
    halted = False
    steps = 0

    def set_zn(value: int):
        return value == 0, bool(value & 0x80)

    while not halted and steps < limit:
        ir = program[pc]
        pc = (pc + 1) & 0xFF
        op, arg = (ir >> 11) & 0x1F, ir & 0xFF
        before = acc

        if op == 0x00: pass
        elif op == 0x01: acc = arg; z, n = set_zn(acc)
        elif op == 0x02: acc = ram[arg]; z, n = set_zn(acc)
        elif op == 0x03: ram[arg] = acc
        elif op in (0x04, 0x09, 0x0D):
            b = ram[arg] if op == 0x04 else (arg if op == 0x09 else 1)
            total = acc + b; acc = total & 0xFF; c = total > 0xFF; z, n = set_zn(acc)
        elif op in (0x05, 0x0A, 0x0E):
            b = ram[arg] if op == 0x05 else (arg if op == 0x0A else 1)
            c = acc >= b; acc = (acc - b) & 0xFF; z, n = set_zn(acc)
        elif op == 0x06: acc &= ram[arg]; c = False; z, n = set_zn(acc)
        elif op == 0x07: acc |= ram[arg]; c = False; z, n = set_zn(acc)
        elif op == 0x08: acc ^= ram[arg]; c = False; z, n = set_zn(acc)
        elif op == 0x0B: c = bool(acc & 0x80); acc = (acc << 1) & 0xFF; z, n = set_zn(acc)
        elif op == 0x0C: c = bool(acc & 0x01); acc >>= 1; z, n = set_zn(acc)
        elif op == 0x0F:
            b = ram[arg]; result = (acc - b) & 0xFF; c = acc >= b; z, n = set_zn(result)
        elif op == 0x10: pc = arg
        elif op == 0x11 and z: pc = arg
        elif op == 0x12 and not z: pc = arg
        elif op == 0x13 and c: pc = arg
        elif op == 0x14 and not c: pc = arg
        elif op == 0x15 and n: pc = arg
        elif op == 0x16: out = acc
        elif op == 0x17: acc = input_port & 0xFF; z, n = set_zn(acc)
        elif op == 0x1F: halted = True
        elif op not in NAMES: raise RuntimeError(f"illegal opcode 0x{op:02X}")

        if trace:
            print(f"step={steps:03d} op={NAMES.get(op,'?'):3s} arg={arg:02X} ACC:{before:02X}->{acc:02X} "
                  f"PC={pc:02X} Z={int(z)} C={int(c)} N={int(n)} OUT={out:02X}")
        steps += 1

    if not halted:
        raise RuntimeError("execution limit reached before HLT")
    return {"acc":acc, "out":out, "steps":steps, "ram":ram, "z":z, "c":c, "n":n}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("program", type=Path)
    parser.add_argument("--input", type=lambda x: int(x, 0), default=0)
    parser.add_argument("--trace", action="store_true")
    args = parser.parse_args()
    state = run(load_program(args.program), args.input, args.trace)
    print(f"halted after {state['steps']} instructions: ACC=0x{state['acc']:02X}, OUT=0x{state['out']:02X}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())