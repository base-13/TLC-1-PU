`ifndef OPCODES_VH
`define OPCODES_VH

`define OPCODE_WIDTH 6

`define ADD 0
`define SUB 1
`define MUL 2
`define AND 3
`define OR 4
`define XOR 5
`define NOT 5
`define LS 6
`define RS 7
`define ARS 8
`define RRS 9
`define ADC 10

`define ILS 11
`define IRS 12
`define IARS 13
`define IRRS 14

`define BZ 15
`define BV 16
`define BC 17
`define BN 18
`define BLT 19
`define BGT 20
`define BULE 21
`define BUGT 22
`define B 23

`define LVAL 24

`define MFR 25
`define MRF 26

`define LOAD 27
`define STORE 28

`define CMP 29

`define SWI 30

`define CP 31

`define HALT 32

`define ALOAD 33
`define ASTORE 34

`define BL 35

`define SWAP 36

`define BD 37

`endif
