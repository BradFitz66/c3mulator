<*
* Contains the prefixed instruction opcode table for the emulator.
*>
module emulator::instructions::instructions_prefixed;
import emulator::instructions::routines;
import emulator::instructions;
struct InstructionPrefix
{
	String disasm;
	InstructionExecute execute;
}

const InstructionPrefix[256] INSTRUCTION_PREFIXES = {
	{ "RLC B"       , routines::@rlc_reg8  (   "b"  ) }, // 0x00
	{ "RLC C"       , routines::@rlc_reg8  (   "c"  ) }, // 0x01
	{ "RLC D"       , routines::@rlc_reg8  (   "d"  ) }, // 0x02
	{ "RLC E"       , routines::@rlc_reg8  (   "e"  ) }, // 0x03
	{ "RLC H"       , routines::@rlc_reg8  (   "h"  ) }, // 0x04
	{ "RLC L"       , routines::@rlc_reg8  (   "l"  ) }, // 0x05
	{ "RLC (HL)"    , routines::@rlc_mem8  (   "hl" ) }, // 0x06
	{ "RLC A"       , routines::@rlc_reg8  (   "a"  ) }, // 0x07
	{ "RRC B"       , routines::@rrc_reg8  (   "b"  ) }, // 0x08
	{ "RRC C"       , routines::@rrc_reg8  (   "c"  ) }, // 0x09
	{ "RRC D"       , routines::@rrc_reg8  (   "d"  ) }, // 0x0A
	{ "RRC E"       , routines::@rrc_reg8  (   "e"  ) }, // 0x0B
	{ "RRC H"       , routines::@rrc_reg8  (   "h"  ) }, // 0x0C
	{ "RRC L"       , routines::@rrc_reg8  (   "l"  ) }, // 0x0D
	{ "RRC (HL)"    , routines::@rrc_mem8  (   "hl" ) }, // 0x0E
	{ "RRC A"       , routines::@rrc_reg8  (   "a"  ) }, // 0x0F
	{ "RL B"        , routines::@rl_reg8   (   "b"  ) }, // 0x10
	{ "RL C"        , routines::@rl_reg8   (   "c"  ) }, // 0x11
	{ "RL D"        , routines::@rl_reg8   (   "d"  ) }, // 0x12
	{ "RL E"        , routines::@rl_reg8   (   "e"  ) }, // 0x13
	{ "RL H"        , routines::@rl_reg8   (   "h"  ) }, // 0x14
	{ "RL L"        , routines::@rl_reg8   (   "l"  ) }, // 0x15
	{ "RL (HL)"     , routines::@rl_mem8   (   "hl" ) }, // 0x16
	{ "RL A"        , routines::@rl_reg8   (   "a"  ) }, // 0x17
	{ "RR B"        , routines::@rr_reg8   (   "b"  ) }, // 0x18
	{ "RR C"        , routines::@rr_reg8   (   "c"  ) }, // 0x19
	{ "RR D"        , routines::@rr_reg8   (   "d"  ) }, // 0x1A
	{ "RR E"        , routines::@rr_reg8   (   "e"  ) }, // 0x1B
	{ "RR H"        , routines::@rr_reg8   (   "h"  ) }, // 0x1C
	{ "RR L"        , routines::@rr_reg8   (   "l"  ) }, // 0x1D
	{ "RR (HL)"     , routines::@rr_mem8   (   "hl" ) }, // 0x1E
	{ "RR A"        , routines::@rr_reg8   (   "a"  ) }, // 0x1F
	{ "SLA B"       , routines::@sla_reg8  (   "b"  ) }, // 0x20
	{ "SLA C"       , routines::@sla_reg8  (   "c"  ) }, // 0x21
	{ "SLA D"       , routines::@sla_reg8  (   "d"  ) }, // 0x22
	{ "SLA E"       , routines::@sla_reg8  (   "e"  ) }, // 0x23
	{ "SLA H"       , routines::@sla_reg8  (   "h"  ) }, // 0x24
	{ "SLA L"       , routines::@sla_reg8  (   "l"  ) }, // 0x25
	{ "SLA (HL)"    , routines::@sla_mem8  (   "hl" ) }, // 0x26
	{ "SLA A"       , routines::@sla_reg8  (   "a"  ) }, // 0x27
	{ "SRA B"       , routines::@sra_reg8  (   "b"  ) }, // 0x28
	{ "SRA C"       , routines::@sra_reg8  (   "c"  ) }, // 0x29
	{ "SRA D"       , routines::@sra_reg8  (   "d"  ) }, // 0x2A
	{ "SRA E"       , routines::@sra_reg8  (   "e"  ) }, // 0x2B
	{ "SRA H"       , routines::@sra_reg8  (   "h"  ) }, // 0x2C
	{ "SRA L"       , routines::@sra_reg8  (   "l"  ) }, // 0x2D
	{ "SRA (HL)"    , routines::@sra_mem8  (   "hl" ) }, // 0x2E
	{ "SRA A"       , routines::@sra_reg8  (   "a"  ) }, // 0x2F
	{ "SWAP B"      , routines::@swap_reg8 (   "b"  ) }, // 0x30
	{ "SWAP C"      , routines::@swap_reg8 (   "c"  ) }, // 0x31
	{ "SWAP D"      , routines::@swap_reg8 (   "d"  ) }, // 0x32
	{ "SWAP E"      , routines::@swap_reg8 (   "e"  ) }, // 0x33
	{ "SWAP H"      , routines::@swap_reg8 (   "h"  ) }, // 0x34
	{ "SWAP L"      , routines::@swap_reg8 (   "l"  ) }, // 0x35
	{ "SWAP (HL)"   , routines::@swap_mem8 (   "hl" ) }, // 0x36
	{ "SWAP A"      , routines::@swap_reg8 (   "a"  ) }, // 0x37
	{ "SRL B"       , routines::@srl_reg8  (   "b"  ) }, // 0x38
	{ "SRL C"       , routines::@srl_reg8  (   "c"  ) }, // 0x39
	{ "SRL D"       , routines::@srl_reg8  (   "d"  ) }, // 0x3A
	{ "SRL E"       , routines::@srl_reg8  (   "e"  ) }, // 0x3B
	{ "SRL H"       , routines::@srl_reg8  (   "h"  ) }, // 0x3C
	{ "SRL L"       , routines::@srl_reg8  (   "l"  ) }, // 0x3D
	{ "SRL (HL)"    , routines::@srl_mem8  (   "hl" ) }, // 0x3E
	{ "SRL A"       , routines::@srl_reg8  (   "a"  ) }, // 0x3F
	{ "BIT 0, B"    , routines::@bit_reg8  (0, "b"  ) }, // 0x40
	{ "BIT 0, C"    , routines::@bit_reg8  (0, "c"  ) }, // 0x41
	{ "BIT 0, D"    , routines::@bit_reg8  (0, "d"  ) }, // 0x42
	{ "BIT 0, E"    , routines::@bit_reg8  (0, "e"  ) }, // 0x43
	{ "BIT 0, H"    , routines::@bit_reg8  (0, "h"  ) }, // 0x44
	{ "BIT 0, L"    , routines::@bit_reg8  (0, "l"  ) }, // 0x45
	{ "BIT 0, (HL)" , routines::@bit_mem8  (0, "hl" ) }, // 0x46
	{ "BIT 0, A"    , routines::@bit_reg8  (0, "a"  ) }, // 0x47
	{ "BIT 1, B"    , routines::@bit_reg8  (1, "b"  ) }, // 0x48
	{ "BIT 1, C"    , routines::@bit_reg8  (1, "c"  ) }, // 0x49
	{ "BIT 1, D"    , routines::@bit_reg8  (1, "d"  ) }, // 0x4A
	{ "BIT 1, E"    , routines::@bit_reg8  (1, "e"  ) }, // 0x4B
	{ "BIT 1, H"    , routines::@bit_reg8  (1, "h"  ) }, // 0x4C
	{ "BIT 1, L"    , routines::@bit_reg8  (1, "l"  ) }, // 0x4D
	{ "BIT 1, (HL)" , routines::@bit_mem8  (1, "hl" ) }, // 0x4E
	{ "BIT 1, A"    , routines::@bit_reg8  (1, "a"  ) }, // 0x4F
	{ "BIT 2, B"    , routines::@bit_reg8  (2, "b"  ) }, // 0x50
	{ "BIT 2, C"    , routines::@bit_reg8  (2, "c"  ) }, // 0x51
	{ "BIT 2, D"    , routines::@bit_reg8  (2, "d"  ) }, // 0x52
	{ "BIT 2, E"    , routines::@bit_reg8  (2, "e"  ) }, // 0x53
	{ "BIT 2, H"    , routines::@bit_reg8  (2, "h"  ) }, // 0x54
	{ "BIT 2, L"    , routines::@bit_reg8  (2, "l"  ) }, // 0x55
	{ "BIT 2, (HL)" , routines::@bit_mem8  (2, "hl" ) }, // 0x56
	{ "BIT 2, A"    , routines::@bit_reg8  (2, "a"  ) }, // 0x57
	{ "BIT 3, B"    , routines::@bit_reg8  (3, "b"  ) }, // 0x58
	{ "BIT 3, C"    , routines::@bit_reg8  (3, "c"  ) }, // 0x59
	{ "BIT 3, D"    , routines::@bit_reg8  (3, "d"  ) }, // 0x5A
	{ "BIT 3, E"    , routines::@bit_reg8  (3, "e"  ) }, // 0x5B
	{ "BIT 3, H"    , routines::@bit_reg8  (3, "h"  ) }, // 0x5C
	{ "BIT 3, L"    , routines::@bit_reg8  (3, "l"  ) }, // 0x5D
	{ "BIT 3, (HL)" , routines::@bit_mem8  (3, "hl" ) }, // 0x5E
	{ "BIT 3, A"    , routines::@bit_reg8  (3, "a"  ) }, // 0x5F
	{ "BIT 4, B"    , routines::@bit_reg8  (4, "b"  ) }, // 0x60
	{ "BIT 4, C"    , routines::@bit_reg8  (4, "c"  ) }, // 0x61
	{ "BIT 4, D"    , routines::@bit_reg8  (4, "d"  ) }, // 0x62
	{ "BIT 4, E"    , routines::@bit_reg8  (4, "e"  ) }, // 0x63
	{ "BIT 4, H"    , routines::@bit_reg8  (4, "h"  ) }, // 0x64
	{ "BIT 4, L"    , routines::@bit_reg8  (4, "l"  ) }, // 0x65
	{ "BIT 4, (HL)" , routines::@bit_mem8  (4, "hl" ) }, // 0x66
	{ "BIT 4, A"    , routines::@bit_reg8  (4, "a"  ) }, // 0x67
	{ "BIT 5, B"    , routines::@bit_reg8  (5, "b"  ) }, // 0x68
	{ "BIT 5, C"    , routines::@bit_reg8  (5, "c"  ) }, // 0x69
	{ "BIT 5, D"    , routines::@bit_reg8  (5, "d"  ) }, // 0x6A
	{ "BIT 5, E"    , routines::@bit_reg8  (5, "e"  ) }, // 0x6B
	{ "BIT 5, H"    , routines::@bit_reg8  (5, "h"  ) }, // 0x6C
	{ "BIT 5, L"    , routines::@bit_reg8  (5, "l"  ) }, // 0x6D
	{ "BIT 5, (HL)" , routines::@bit_mem8  (5, "hl" ) }, // 0x6E
	{ "BIT 5, A"    , routines::@bit_reg8  (5, "a"  ) }, // 0x6F
	{ "BIT 6, B"    , routines::@bit_reg8  (6, "b"  ) }, // 0x70
	{ "BIT 6, C"    , routines::@bit_reg8  (6, "c"  ) }, // 0x71
	{ "BIT 6, D"    , routines::@bit_reg8  (6, "d"  ) }, // 0x72
	{ "BIT 6, E"    , routines::@bit_reg8  (6, "e"  ) }, // 0x73
	{ "BIT 6, H"    , routines::@bit_reg8  (6, "h"  ) }, // 0x74
	{ "BIT 6, L"    , routines::@bit_reg8  (6, "l"  ) }, // 0x75
	{ "BIT 6, (HL)" , routines::@bit_mem8  (6, "hl" ) }, // 0x76
	{ "BIT 6, A"    , routines::@bit_reg8  (6, "a"  ) }, // 0x77
	{ "BIT 7, B"    , routines::@bit_reg8  (7, "b"  ) }, // 0x78
	{ "BIT 7, C"    , routines::@bit_reg8  (7, "c"  ) }, // 0x79
	{ "BIT 7, D"    , routines::@bit_reg8  (7, "d"  ) }, // 0x7A
	{ "BIT 7, E"    , routines::@bit_reg8  (7, "e"  ) }, // 0x7B
	{ "BIT 7, H"    , routines::@bit_reg8  (7, "h"  ) }, // 0x7C
	{ "BIT 7, L"    , routines::@bit_reg8  (7, "l"  ) }, // 0x7D
	{ "BIT 7, (HL)" , routines::@bit_mem8  (7, "hl" ) }, // 0x7E
	{ "BIT 7, A"    , routines::@bit_reg8  (7, "a"  ) }, // 0x7F
	{ "RES 0, B"    , routines::@res_reg8  (0, "b"  ) }, // 0x80
	{ "RES 0, C"    , routines::@res_reg8  (0, "c"  ) }, // 0x81
	{ "RES 0, D"    , routines::@res_reg8  (0, "d"  ) }, // 0x82
	{ "RES 0, E"    , routines::@res_reg8  (0, "e"  ) }, // 0x83
	{ "RES 0, H"    , routines::@res_reg8  (0, "h"  ) }, // 0x84
	{ "RES 0, L"    , routines::@res_reg8  (0, "l"  ) }, // 0x85
	{ "RES 0, (HL)" , routines::@res_mem8  (0, "hl" ) }, // 0x86
	{ "RES 0, A"    , routines::@res_reg8  (0, "a"  ) }, // 0x87
	{ "RES 1, B"    , routines::@res_reg8  (1, "b"  ) }, // 0x88
	{ "RES 1, C"    , routines::@res_reg8  (1, "c"  ) }, // 0x89
	{ "RES 1, D"    , routines::@res_reg8  (1, "d"  ) }, // 0x8A
	{ "RES 1, E"    , routines::@res_reg8  (1, "e"  ) }, // 0x8B
	{ "RES 1, H"    , routines::@res_reg8  (1, "h"  ) }, // 0x8C
	{ "RES 1, L"    , routines::@res_reg8  (1, "l"  ) }, // 0x8D
	{ "RES 1, (HL)" , routines::@res_mem8  (1, "hl" ) }, // 0x8E
	{ "RES 1, A"    , routines::@res_reg8  (1, "a"  ) }, // 0x8F
	{ "RES 2, B"    , routines::@res_reg8  (2, "b"  ) }, // 0x90
	{ "RES 2, C"    , routines::@res_reg8  (2, "c"  ) }, // 0x91
	{ "RES 2, D"    , routines::@res_reg8  (2, "d"  ) }, // 0x92
	{ "RES 2, E"    , routines::@res_reg8  (2, "e"  ) }, // 0x93
	{ "RES 2, H"    , routines::@res_reg8  (2, "h"  ) }, // 0x94
	{ "RES 2, L"    , routines::@res_reg8  (2, "l"  ) }, // 0x95
	{ "RES 2, (HL)" , routines::@res_mem8  (2, "hl" ) }, // 0x96
	{ "RES 2, A"    , routines::@res_reg8  (2, "a"  ) }, // 0x97
	{ "RES 3, B"    , routines::@res_reg8  (3, "b"  ) }, // 0x98
	{ "RES 3, C"    , routines::@res_reg8  (3, "c"  ) }, // 0x99
	{ "RES 3, D"    , routines::@res_reg8  (3, "d"  ) }, // 0x9A
	{ "RES 3, E"    , routines::@res_reg8  (3, "e"  ) }, // 0x9B
	{ "RES 3, H"    , routines::@res_reg8  (3, "h"  ) }, // 0x9C
	{ "RES 3, L"    , routines::@res_reg8  (3, "l"  ) }, // 0x9D
	{ "RES 3, (HL)" , routines::@res_mem8  (3, "hl" ) }, // 0x9E
	{ "RES 3, A"    , routines::@res_reg8  (3, "a"  ) }, // 0x9F
	{ "RES 4, B"    , routines::@res_reg8  (4, "b"  ) }, // 0xA0
	{ "RES 4, C"    , routines::@res_reg8  (4, "c"  ) }, // 0xA1
	{ "RES 4, D"    , routines::@res_reg8  (4, "d"  ) }, // 0xA2
	{ "RES 4, E"    , routines::@res_reg8  (4, "e"  ) }, // 0xA3
	{ "RES 4, H"    , routines::@res_reg8  (4, "h"  ) }, // 0xA4
	{ "RES 4, L"    , routines::@res_reg8  (4, "l"  ) }, // 0xA5
	{ "RES 4, (HL)" , routines::@res_mem8  (4, "hl" ) }, // 0xA6
	{ "RES 4, A"    , routines::@res_reg8  (4, "a"  ) }, // 0xA7
	{ "RES 5, B"    , routines::@res_reg8  (5, "b"  ) }, // 0xA8
	{ "RES 5, C"    , routines::@res_reg8  (5, "c"  ) }, // 0xA9
	{ "RES 5, D"    , routines::@res_reg8  (5, "d"  ) }, // 0xAA
	{ "RES 5, E"    , routines::@res_reg8  (5, "e"  ) }, // 0xAB
	{ "RES 5, H"    , routines::@res_reg8  (5, "h"  ) }, // 0xAC
	{ "RES 5, L"    , routines::@res_reg8  (5, "l"  ) }, // 0xAD
	{ "RES 5, (HL)" , routines::@res_mem8  (5, "hl" ) }, // 0xAE
	{ "RES 5, A"    , routines::@res_reg8  (5, "a"  ) }, // 0xAF
	{ "RES 6, B"    , routines::@res_reg8  (6, "b"  ) }, // 0xB0
	{ "RES 6, C"    , routines::@res_reg8  (6, "c"  ) }, // 0xB1
	{ "RES 6, D"    , routines::@res_reg8  (6, "d"  ) }, // 0xB2
	{ "RES 6, E"    , routines::@res_reg8  (6, "e"  ) }, // 0xB3
	{ "RES 6, H"    , routines::@res_reg8  (6, "h"  ) }, // 0xB4
	{ "RES 6, L"    , routines::@res_reg8  (6, "l"  ) }, // 0xB5
	{ "RES 6, (HL)" , routines::@res_mem8  (6, "hl" ) }, // 0xB6
	{ "RES 6, A"    , routines::@res_reg8  (6, "a"  ) }, // 0xB7
	{ "RES 7, B"    , routines::@res_reg8  (7, "b"  ) }, // 0xB8
	{ "RES 7, C"    , routines::@res_reg8  (7, "c"  ) }, // 0xB9
	{ "RES 7, D"    , routines::@res_reg8  (7, "d"  ) }, // 0xBA
	{ "RES 7, E"    , routines::@res_reg8  (7, "e"  ) }, // 0xBB
	{ "RES 7, H"    , routines::@res_reg8  (7, "h"  ) }, // 0xBC
	{ "RES 7, L"    , routines::@res_reg8  (7, "l"  ) }, // 0xBD
	{ "RES 7, (HL)" , routines::@res_mem8  (7, "hl" ) }, // 0xBE
	{ "RES 7, A"    , routines::@res_reg8  (7, "a"  ) }, // 0xBF
	{ "SET 0, B"    , routines::@set_reg8  (0, "b"  ) }, // 0xC0
	{ "SET 0, C"    , routines::@set_reg8  (0, "c"  ) }, // 0xC1
	{ "SET 0, D"    , routines::@set_reg8  (0, "d"  ) }, // 0xC2
	{ "SET 0, E"    , routines::@set_reg8  (0, "e"  ) }, // 0xC3
	{ "SET 0, H"    , routines::@set_reg8  (0, "h"  ) }, // 0xC4
	{ "SET 0, L"    , routines::@set_reg8  (0, "l"  ) }, // 0xC5
	{ "SET 0, (HL)" , routines::@set_mem8  (0, "hl" ) }, // 0xC6
	{ "SET 0, A"    , routines::@set_reg8  (0, "a"  ) }, // 0xC7
	{ "SET 1, B"    , routines::@set_reg8  (1, "b"  ) }, // 0xC8
	{ "SET 1, C"    , routines::@set_reg8  (1, "c"  ) }, // 0xC9
	{ "SET 1, D"    , routines::@set_reg8  (1, "d"  ) }, // 0xCA
	{ "SET 1, E"    , routines::@set_reg8  (1, "e"  ) }, // 0xCB
	{ "SET 1, H"    , routines::@set_reg8  (1, "h"  ) }, // 0xCC
	{ "SET 1, L"    , routines::@set_reg8  (1, "l"  ) }, // 0xCD
	{ "SET 1, (HL)" , routines::@set_mem8  (1, "hl" ) }, // 0xCE
	{ "SET 1, A"    , routines::@set_reg8  (1, "a"  ) }, // 0xCF
	{ "SET 2, B"    , routines::@set_reg8  (2, "b"  ) }, // 0xD0
	{ "SET 2, C"    , routines::@set_reg8  (2, "c"  ) }, // 0xD1
	{ "SET 2, D"    , routines::@set_reg8  (2, "d"  ) }, // 0xD2
	{ "SET 2, E"    , routines::@set_reg8  (2, "e"  ) }, // 0xD3
	{ "SET 2, H"    , routines::@set_reg8  (2, "h"  ) }, // 0xD4
	{ "SET 2, L"    , routines::@set_reg8  (2, "l"  ) }, // 0xD5
	{ "SET 2, (HL)" , routines::@set_mem8  (2, "hl" ) }, // 0xD6
	{ "SET 2, A"    , routines::@set_reg8  (2, "a"  ) }, // 0xD7
	{ "SET 3, B"    , routines::@set_reg8  (3, "b"  ) }, // 0xD8
	{ "SET 3, C"    , routines::@set_reg8  (3, "c"  ) }, // 0xD9
	{ "SET 3, D"    , routines::@set_reg8  (3, "d"  ) }, // 0xDA
	{ "SET 3, E"    , routines::@set_reg8  (3, "e"  ) }, // 0xDB
	{ "SET 3, H"    , routines::@set_reg8  (3, "h"  ) }, // 0xDC
	{ "SET 3, L"    , routines::@set_reg8  (3, "l"  ) }, // 0xDD
	{ "SET 3, (HL)" , routines::@set_mem8  (3, "hl" ) }, // 0xDE
	{ "SET 3, A"    , routines::@set_reg8  (3, "a"  ) }, // 0xDF
	{ "SET 4, B"    , routines::@set_reg8  (4, "b"  ) }, // 0xE0
	{ "SET 4, C"    , routines::@set_reg8  (4, "c"  ) }, // 0xE1
	{ "SET 4, D"    , routines::@set_reg8  (4, "d"  ) }, // 0xE2
	{ "SET 4, E"    , routines::@set_reg8  (4, "e"  ) }, // 0xE3
	{ "SET 4, H"    , routines::@set_reg8  (4, "h"  ) }, // 0xE4
	{ "SET 4, L"    , routines::@set_reg8  (4, "l"  ) }, // 0xE5
	{ "SET 4, (HL)" , routines::@set_mem8  (4, "hl" ) }, // 0xE6
	{ "SET 4, A"    , routines::@set_reg8  (4, "a"  ) }, // 0xE7
	{ "SET 5, B"    , routines::@set_reg8  (5, "b"  ) }, // 0xE8
	{ "SET 5, C"    , routines::@set_reg8  (5, "c"  ) }, // 0xE9
	{ "SET 5, D"    , routines::@set_reg8  (5, "d"  ) }, // 0xEA
	{ "SET 5, E"    , routines::@set_reg8  (5, "e"  ) }, // 0xEB
	{ "SET 5, H"    , routines::@set_reg8  (5, "h"  ) }, // 0xEC
	{ "SET 5, L"    , routines::@set_reg8  (5, "l"  ) }, // 0xED
	{ "SET 5, (HL)" , routines::@set_mem8  (5, "hl" ) }, // 0xEE
	{ "SET 5, A"    , routines::@set_reg8  (5, "a"  ) }, // 0xEF
	{ "SET 6, B"    , routines::@set_reg8  (6, "b"  ) }, // 0xF0
	{ "SET 6, C"    , routines::@set_reg8  (6, "c"  ) }, // 0xF1
	{ "SET 6, D"    , routines::@set_reg8  (6, "d"  ) }, // 0xF2
	{ "SET 6, E"    , routines::@set_reg8  (6, "e"  ) }, // 0xF3
	{ "SET 6, H"    , routines::@set_reg8  (6, "h"  ) }, // 0xF4
	{ "SET 6, L"    , routines::@set_reg8  (6, "l"  ) }, // 0xF5
	{ "SET 6, (HL)" , routines::@set_mem8  (6, "hl" ) }, // 0xF6
	{ "SET 6, A"    , routines::@set_reg8  (6, "a"  ) }, // 0xF7
	{ "SET 7, B"    , routines::@set_reg8  (7, "b"  ) }, // 0xF8
	{ "SET 7, C"    , routines::@set_reg8  (7, "c"  ) }, // 0xF9
	{ "SET 7, D"    , routines::@set_reg8  (7, "d"  ) }, // 0xFA
	{ "SET 7, E"    , routines::@set_reg8  (7, "e"  ) }, // 0xFB
	{ "SET 7, H"    , routines::@set_reg8  (7, "h"  ) }, // 0xFC
	{ "SET 7, L"    , routines::@set_reg8  (7, "l"  ) }, // 0xFD
	{ "SET 7, (HL)" , routines::@set_mem8  (7, "hl" ) }, // 0xFE
	{ "SET 7, A"    , routines::@set_reg8  (7, "a"  ) }, // 0xFF
};