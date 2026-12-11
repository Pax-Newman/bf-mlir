from typing import Optional
from contextlib import contextmanager
import sys
from argparse import ArgumentParser
from dataclasses import dataclass
from enum import Enum, auto


class Builder:
    def __init__(self):
        self.lines: list[str] = []
        self.indent: int = 0
        self.next_id: int = 0

    def ssa(self, prefix: str = "v") -> str:
        name = f"%{prefix}{self.next_id}"
        self.next_id += 1
        return name

    def emit(self, line: str) -> None:
        self.lines.append("  " * self.indent + line)

    @contextmanager
    def block(self, header: str, footer: str = "}"):
        self.emit(header)
        self.indent += 1
        try:
            yield
        finally:
            self.indent -= 1
            self.emit(footer)

    def build(self) -> str:
        return "\n".join(self.lines)

    def alloc(self) -> str:
        ssa = self.ssa("tape")
        self.emit(f"{ssa} = bf.alloc : !bf.tape")

        return ssa

    def dealloc(self, tape: str) -> None:
        self.emit(f"bf.dealloc {tape} : !bf.tape")

    def add(self, tape: str, amount: int) -> None:
        self.emit(f"bf.add {tape}, {amount} : !bf.tape")

    def move(self, tape: str, amount: int) -> None:
        self.emit(f"bf.move {tape}, {amount} : !bf.tape")

    def read(self, tape: str) -> None:
        self.emit(f"bf.read {tape} : !bf.tape")

    def write(self, tape: str) -> None:
        self.emit(f"bf.write {tape} : !bf.tape")

    @contextmanager
    def loop(self, tape: str):
        with self.block(f"bf.loop {tape} : !bf.tape {{"):
            yield
            self.emit("bf.yield")


class Op: ...


class BasicOp(Op, Enum):
    INCVAL = auto()
    DECVAL = auto()
    INCPTR = auto()
    DECPTR = auto()
    READBYTE = auto()
    WRITEBYTE = auto()
    PLACEHOLDER = auto()


@dataclass(slots=True, frozen=True)
class LoopOp(Op):
    start: int
    end: int


def parse(program: str) -> list[Op]:

    arena = []
    brackets = []

    for char in program:
        match char:
            case "+":
                arena.append(BasicOp.INCVAL)
            case "-":
                arena.append(BasicOp.DECVAL)
            case ">":
                arena.append(BasicOp.INCPTR)
            case "<":
                arena.append(BasicOp.DECPTR)
            case ",":
                arena.append(BasicOp.READBYTE)
            case ".":
                arena.append(BasicOp.WRITEBYTE)
            case "[":
                brackets.append(len(arena))
                arena.append(BasicOp.PLACEHOLDER)
            case "]":
                try:
                    matching_bracket_idx = brackets.pop()
                    arena[matching_bracket_idx] = LoopOp(
                        start=matching_bracket_idx + 1, end=len(arena)
                    )
                except IndexError:
                    raise Exception("Unmatched `]`")

    if len(brackets) != 0:
        raise Exception("Unmatched `[`")

    return arena


def build_program(
    builder: Builder,
    program: list[Op],
    start: int = 0,
    end: Optional[int] = None,
) -> Builder:

    def _build(
        builder: Builder,
        program: list[Op],
        start: int = 0,
        end: Optional[int] = None,
        tape: Optional[str] = None,
    ):
        i = start
        if end is None:
            end = len(program)
        while i < end:
            op = program[i]

            match op:
                case BasicOp.INCVAL:
                    builder.add(tape, 1)
                    i += 1
                case BasicOp.DECVAL:
                    builder.add(tape, -1)
                    i += 1
                case BasicOp.INCPTR:
                    builder.move(tape, 1)
                    i += 1
                case BasicOp.DECPTR:
                    builder.move(tape, -1)
                    i += 1
                case BasicOp.READBYTE:
                    builder.read(tape)
                    i += 1
                case BasicOp.WRITEBYTE:
                    builder.write(tape)
                    i += 1
                case LoopOp(loop_start, loop_end):
                    with builder.loop(tape):
                        _build(
                            builder,
                            program,
                            start=loop_start,
                            end=loop_end,
                            tape=tape,
                        )
                    i = loop_end
                case _:
                    i += 1

    with builder.block(header="func.func @main() -> i32 {"):
        tape = builder.alloc()
        _build(builder, program, tape=tape)
        builder.dealloc(tape)
        builder.emit("%c0 = arith.constant 0 : i32")
        builder.emit("return %c0 : i32")

    return builder


def main(argv):

    parser = ArgumentParser()

    parser.add_argument("-i", "--input", dest="input", required=False)
    parser.add_argument("-o", "--output", dest="output", required=False)

    args = parser.parse_args(argv[1:])

    builder = Builder()

    if args.input is not None:
        with open(args.input) as f:
            source = f.read()
    else:
        source = sys.stdin.read()

    ast = parse(source)
    builder = build_program(builder, ast)

    if args.output is not None:
        with open(args.output, "w") as f:
            f.write(builder.build())
    else:
        print(builder.build())


if __name__ == "__main__":
    main(sys.argv)
