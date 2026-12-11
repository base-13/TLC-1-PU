from dataclasses import dataclass
from enum import Enum
from pathlib import Path
from sys import argv


class Opcode(Enum):
    ADD = 0
    SUB = 1
    MUL = 2
    AND = 3
    OR = 4
    XOR = 5
    NOT = 6
    LS = 7
    RS = 8
    ARS = 9
    RRS = 10
    ADC = 11
    ILS = 12
    IRS = 13
    IARS = 14
    IRRS = 15
    BZ = 16
    BV = 17
    BC = 18
    BN = 19
    BLT = 20
    BGT = 21
    BULE = 22
    BUGT = 23
    B = 24
    BL = 25
    BD = 26
    LVAL = 27
    CMP = 28
    SWI = 29
    CP = 30
    HALT = 31
    MFR = 32
    MRF = 33
    LOAD = 34
    STORE = 35
    ALOAD = 36
    ASTORE = 37
    SWAP = 38


@dataclass(frozen=True)
class Test:
    instruction: int

    opcode: Opcode
    r1: int
    r2: int
    r3: int
    imm: int

    invalid_instruction: bool


def decode(instruction: int) -> tuple[Opcode, int, int, int, int, bool]:
    decoded_instruction = Opcode(0), 0, 0, 0, 0, True

    match (instruction & 0xFE00) >> 9:
        case (
            0b0000000
            | 0b0000100
            | 0b0001000
            | 0b0001100
            | 0b0010000
            | 0b0010100
            | 0b0011000
            | 0b0011100
            | 0b0100000
            | 0b0100100
            | 0b0101000
            | 0b0101100
        ):
            r3 = instruction & 0b111
            r1 = (instruction >> 3) & 0b111
            r2 = (instruction >> 6) & 0b111

            match (instruction & 0x7800) >> 11:
                case 0b00000:
                    opcode = Opcode.ADD
                case 0b00001:
                    opcode = Opcode.NOT
                case 0b00010:
                    opcode = Opcode.SUB
                case 0b00011:
                    opcode = Opcode.LS
                case 0b00100:
                    opcode = Opcode.MUL
                case 0b00101:
                    opcode = Opcode.RS
                case 0b00110:
                    opcode = Opcode.AND
                case 0b00111:
                    opcode = Opcode.ARS
                case 0b01000:
                    opcode = Opcode.OR
                case 0b01001:
                    opcode = Opcode.RRS
                case 0b01010:
                    opcode = Opcode.XOR
                case 0b01011:
                    opcode = Opcode.ADC

            decoded_instruction = opcode, r1, r2, r3, 0, False

        case 0b0000010 | 0b0000011:
            decoded_instruction = (
                Opcode.BD,
                instruction & 0b111,
                0,
                0,
                (instruction >> 3) & 0x7F,
                False,
            )

        case (
            0b0110000
            | 0b0110001
            | 0b0110010
            | 0b0110011
            | 0b0110100
            | 0b0110101
            | 0b0110110
            | 0b0110111
            | 0b0111111
        ):
            match (instruction >> 9) & 0b1111:
                case 0b0000:
                    opcode = Opcode.BZ
                case 0b0001:
                    opcode = Opcode.BV
                case 0b0010:
                    opcode = Opcode.BC
                case 0b0011:
                    opcode = Opcode.BN
                case 0b0100:
                    opcode = Opcode.BLT
                case 0b0101:
                    opcode = Opcode.BGT
                case 0b0110:
                    opcode = Opcode.BULE
                case 0b0111:
                    opcode = Opcode.BUGT
                case 0b1111:
                    opcode = Opcode.B

            decoded_instruction = opcode, 0, 0, 0, instruction & 0x1FF, False

        case 0b0111000:
            decoded_instruction = Opcode.SWI, 0, 0, 0, 0, False

        case 0b0111001:
            decoded_instruction = Opcode.HALT, 0, 0, 0, 0, False

        case 0b0111010 | 0b0111011:
            decoded_instruction = Opcode.LVAL, 0, 0, 0, instruction & 0x3FF, False

        case 0b0111110:
            if (instruction >> 8) & 1:
                opcode = Opcode.MRF
            else:
                opcode = Opcode.MFR

            decoded_instruction = opcode, instruction & 0b111, 0, 0, 0, False

        case 0b0111100 | 0b0111101:
            decoded_instruction = (
                Opcode.CMP,
                instruction & 0b111,
                (instruction >> 3) & 0b111,
                0,
                (instruction >> 6) & 0b1111,
                False,
            )

        case (
            0b1000000
            | 0b1000001
            | 0b1000010
            | 0b1000011
            | 0b1000100
            | 0b1000101
            | 0b1000110
            | 0b1000111
        ):
            match (instruction >> 6) & 0b11:
                case 0b00:
                    opcode = Opcode.ILS
                case 0b01:
                    opcode = Opcode.IRS
                case 0b10:
                    opcode = Opcode.IARS
                case 0b11:
                    opcode = Opcode.IRRS

            decoded_instruction = (
                opcode,
                (instruction >> 3) & 0b111,
                0,
                instruction & 0b111,
                (instruction >> 8) & 0xF,
                False,
            )

        case (
            0b1001000
            | 0b1001001
            | 0b1001010
            | 0b1001011
            | 0b1001100
            | 0b1001101
            | 0b1001110
            | 0b1001111
        ):
            decoded_instruction = (
                Opcode.CP,
                (instruction >> 3) & 0b111,
                0,
                instruction & 0b111,
                (instruction >> 6) & 0x3F,
                False,
            )

        case (
            0b1010000
            | 0b1010001
            | 0b1010010
            | 0b1010011
            | 0b1010100
            | 0b1010101
            | 0b1010110
            | 0b1010111
            | 0b1011000
            | 0b1011001
            | 0b1011010
            | 0b1011011
            | 0b1011100
            | 0b1011101
            | 0b1011110
            | 0b1011111
        ):
            decoded_instruction = (
                Opcode.ALOAD if (instruction >> 12) & 1 else Opcode.ASTORE,
                instruction & 0b111,
                (instruction >> 3) & 0b111,
                0,
                (instruction >> 6) & 0x3F,
                False,
            )

        case (
            0b1100000
            | 0b1100001
            | 0b1100010
            | 0b1100011
            | 0b1100100
            | 0b1100101
            | 0b1100110
            | 0b1100111
        ):
            decoded_instruction = (
                Opcode.BL,
                instruction & 0b111,
                0,
                0,
                (instruction >> 3) & 0x1FF,
                False,
            )

        case (
            0b1101000
            | 0b1101001
            | 0b1101010
            | 0b1101011
            | 0b1101100
            | 0b1101101
            | 0b1101110
            | 0b1101111
        ):
            decoded_instruction = (
                Opcode.SWAP,
                (instruction >> 3) & 0b111,
                0,
                instruction & 0b111,
                (instruction >> 6) & 0x3F,
                False,
            )

        case (
            0b1110000
            | 0b1110001
            | 0b1110010
            | 0b1110011
            | 0b1110100
            | 0b1110101
            | 0b1110110
            | 0b1110111
            | 0b1111000
            | 0b1111001
            | 0b1111010
            | 0b1111011
            | 0b1111100
            | 0b1111101
            | 0b1111110
            | 0b1111111
        ):
            decoded_instruction = (
                Opcode.LOAD if (instruction >> 12) & 1 else Opcode.STORE,
                instruction & 0b111,
                (instruction >> 3) & 0b111,
                0,
                (instruction >> 6) & 0x3F,
                False,
            )

    return decoded_instruction


def gen_test_string(test: Test) -> str:
    test_format = "test({instruction}, {opcode}, {r1}, {r2}, {r3}, {imm}, {invalid})"

    return test_format.format(
        instruction=test.instruction,
        opcode=test.opcode.value,
        r1=test.r1,
        r2=test.r2,
        r3=test.r3,
        imm=test.imm,
        invalid=int(test.invalid_instruction),
    )


if len(argv) == 1:
    tests = []

    for test_i in range(2**16):
        decoded_instr = decode(test_i)

        tests.append(Test(test_i, *decoded_instr))

    test_file = (
        "module decoder_tb;\n"
        "\n"
        "decoder_tb_helper h();\n"
        "\n"
        "  initial begin\n"
        "    h.test_enable(32'hAAAA);\n"
        "\n"
        f"{'\n'.join([f'    h.{gen_test_string(test)};' for test in tests])}\n"
        "    h.finish();\n"
        "  end\n"
        "\n"
        "endmodule\n"
    )

    with open(Path(__file__).resolve().parent / "decoder_tb.v", "w") as f:
        f.write(test_file)
else:
    for arg in argv[1:]:
        instr = int(arg, 2)
        decoded_instr = Test(instr, *decode(instr))

        print(f"instr  : {decoded_instr.instruction:016b}")
        print(f"opcode : {decoded_instr.opcode} {decoded_instr.opcode.value}")
        print(f"r1     : {decoded_instr.r1:03b}")
        print(f"r2     : {decoded_instr.r2:03b}")
        print(f"r3     : {decoded_instr.r3:03b}")
        print(f"imm    : {decoded_instr.imm:010b}")
        print(f"invalid: {decoded_instr.invalid_instruction}")
        print()
