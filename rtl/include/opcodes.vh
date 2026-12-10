`ifndef OPCODES_VH
`define OPCODES_VH

`define OPCODE_WIDTH 6

`define ADD 0
`define SUB 1
`define MUL 2
`define AND 3
`define OR 4
`define XOR 5
`define NOT 6
`define LS 7
`define RS 8
`define ARS 9
`define RRS 10
`define ADC 11

`define ILS 12
`define IRS 13
`define IARS 14
`define IRRS 15

`define BZ 16
`define BV 17
`define BC 18
`define BN 19
`define BLT 20
`define BGT 21
`define BULE 22
`define BUGT 23
`define B 24
`define BL 25
`define BD 26

`define LVAL 27
`define CMP 28
`define SWI 29
`define CP 30
`define HALT 31

`define MFR 32
`define MRF 33

`define LOAD 34
`define STORE 35

`define ALOAD 36
`define ASTORE 37

`define SWAP 38

`endif
