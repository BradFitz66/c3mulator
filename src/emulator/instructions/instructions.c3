<*
* Contains the implementations of various CPU instruction functions for the emulator as-well as the unprefixed instruction opcode table.
*>
module emulator::instructions;
import emulator::cpu;
import emulator::instructions::routines;
import emulator::memory;

import std::io;

alias InstructionExecute = fn void(Cpu* cpu);
struct Instruction
{
	String disasm;
	char length;
	InstructionExecute execute;
}



fn void instruction_noop(Cpu* cpu)
{
	cpu.advance_clocks( 4);
}

fn void instruction_jp_imm16(Cpu* cpu)
{
	cpu.advance_clocks( 4); 
	uint temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.registers.pc &= 0xFFFF;
	cpu.advance_clocks( 4);
	temp |= ((uint)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu)) << 8;
	cpu.registers.pc &= 0xFFFF;
	cpu.advance_clocks( 4);
	cpu.registers.pc = (ushort)temp;
	cpu.advance_clocks( 4);
}

fn void instruction_jp_hl(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.registers.pc = cpu.registers.hl;
}

fn void instruction_stop(Cpu* cpu)
{
	io::printf("Executing STOP instruction\n");
	cpu.advance_clocks(4);
	if (cpu.memory.memory_bus_read(cpu.registers.pc++, cpu) != 0x00) {
		io::printf("Corrupted STOP instruction at address 0x%04X", cpu.registers.pc);
	}
	cpu.advance_clocks(4);
	cpu.timer.write_div(0);
	cpu.halt_count = CPU_STOPPED;
}

fn void instruction_xor_a(Cpu* cpu)
{
	cpu.registers.a = 0;
	cpu.registers.f = 0;
	cpu.set_flag(ZERO_FLAG, 1);
	cpu.advance_clocks(4);
}

fn void instruction_xor_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.advance_clocks(4);
	cpu.registers.a ^= cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_rlca(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(ZERO_FLAG,0);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,(char)((cpu.registers.a & 0x80) != 0));
	cpu.registers.a = (cpu.registers.a << 1) | cpu.get_flag(CARRY_FLAG);
}

fn void instruction_rrca(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(ZERO_FLAG,0);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,(char)((cpu.registers.a & 0x01) != 0));
	cpu.registers.a = (cpu.registers.a >> 1) | (cpu.get_flag(CARRY_FLAG) << 7);
}

fn void instruction_rla(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char carry = cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(ZERO_FLAG,0);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	char temp = cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(CARRY_FLAG,(char)((cpu.registers.a & 0x80) != 0));
	cpu.registers.a = (cpu.registers.a << 1) | temp;
}

fn void instruction_rra(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(ZERO_FLAG,0);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	char temp = cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(CARRY_FLAG,(char)((cpu.registers.a & 0x01) != 0));
	cpu.registers.a = (cpu.registers.a >> 1) | (temp << 7);
}

fn void instruction_jr_rel8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.advance_clocks(4);
	cpu.registers.pc = (ushort)((int)cpu.registers.pc + (ichar)temp);
	cpu.advance_clocks(4);
}

fn void instruction_daa(Cpu* cpu)
{
	cpu.advance_clocks(4);
	if(cpu.get_flag(SUBTRACT_FLAG) == 0){
		if(cpu.get_flag(CARRY_FLAG) == 1 || cpu.registers.a > 0x99) {
			cpu.registers.a += 0x60;
			cpu.set_flag(CARRY_FLAG,1);
		}
		if(cpu.get_flag(HALF_CARRY_FLAG) == 1 || (cpu.registers.a & 0x0F) > 0x09) {
			cpu.registers.a += 0x6;
		}
	}	
	else{
		if(cpu.get_flag(CARRY_FLAG) == 1) {
			cpu.registers.a -= 0x60;
		}
		if(cpu.get_flag(HALF_CARRY_FLAG) == 1) {
			cpu.registers.a -= 0x6;
		}
	}
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
	cpu.set_flag(HALF_CARRY_FLAG,0);
}

fn void instruction_add_hl_hl(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(CARRY_FLAG, (char)((cpu.registers.hl & 0x8000) != 0));
	cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.hl & 0x0800) != 0));
	cpu.advance_clocks(4);
	cpu.registers.hl = (cpu.registers.hl << 1) & 0xFFFF;
}

fn void instruction_cpl(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG,1);
	cpu.registers.a = ~cpu.registers.a;
}

fn void instruction_scf(Cpu* cpu)
{
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,1);
	cpu.advance_clocks(4);
}

fn void instruction_halt(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char interrupts_enable = cpu.memory.ie;
	char interrupts_flags = cpu.memory.data[0xFF0F];
	bool interrupt_pending = ((interrupts_enable & interrupts_flags) & 0x1F) != 0;
	if(!cpu.master_interrupts_enabled && interrupt_pending){
		cpu.halt_bug = true;
	}
	else{
		cpu.halt_count = CPU_HALTED;
	}
}

fn void instruction_ccf(Cpu* cpu){
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG, (char)!cpu.get_flag(CARRY_FLAG));
}

fn void instruction_add_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	uint temp_a = cpu.registers.a;
	uint temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((temp_a & 0x0F) + (temp_hl & 0x0F) > 0x0F));
	cpu.registers.a += (char)temp_hl;
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
	cpu.set_flag(CARRY_FLAG, (char)(cpu.registers.a < temp_a));
}

fn void instruction_add_a_a(Cpu* cpu){
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,(char)((cpu.registers.a & (char)memory::bit(3))!=0));
	cpu.set_flag(CARRY_FLAG,(char)((cpu.registers.a & (char)memory::bit(7))!=0));
	cpu.registers.a += cpu.registers.a;
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_adc_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	uint temp_a = cpu.registers.a + temp_hl + cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG, (char)(((cpu.registers.a & 0xF) + (temp_hl & 0xF)) + cpu.get_flag(CARRY_FLAG)>0xF));
	cpu.set_flag(CARRY_FLAG, (char)(temp_a > 0xFF));
	temp_a &= 0xFF;
	cpu.registers.a = (char)temp_a;
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_adc_a_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	uint temp_a = (((uint)cpu.registers.a)<<1)+cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.a & 0x08)!=0));
	cpu.set_flag(CARRY_FLAG, (char)(temp_a > 0xFF));
	temp_a &= 0xFF;
	cpu.registers.a = (char)temp_a;
	cpu.set_flag(ZERO_FLAG, (char)(temp_a == 0));
}

fn void instruction_adc_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp_a = cpu.registers.a;
	uint temp_n = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	uint carry = cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((temp_a & 0x0F) + (temp_n & 0x0F) + carry > 0x0F));
	cpu.set_flag(CARRY_FLAG, (char)(temp_a + temp_n + carry > 0xFF));
	cpu.advance_clocks(4);
	cpu.registers.a += (char)(temp_n + carry);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_add_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp_a = cpu.registers.a;
	uint temp_n = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((temp_a & 0xF) + (temp_n & 0xF) > 0xF));	
	cpu.registers.a += (char)temp_n;	
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
	cpu.set_flag(CARRY_FLAG, (char)(cpu.registers.a < temp_a));
}

fn void instruction_add_sp_rel8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	ichar temp_d = (ichar)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.advance_clocks(4);
	cpu.set_flag(ZERO_FLAG,0);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(CARRY_FLAG, (char)(((cpu.registers.sp & 0x00FF) + (temp_d & 0x00FF)) > 0x00FF));
	cpu.set_flag(HALF_CARRY_FLAG, (char)(((cpu.registers.sp & 0x000F) + (temp_d & 0x000F)) > 0x000F));
	cpu.advance_clocks(4);
	cpu.registers.sp = (ushort)(cpu.registers.sp + temp_d);
	cpu.advance_clocks(4);
}

fn void instruction_sub_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.a & 0x0F) < (temp_hl & 0x0F)));
	cpu.set_flag(CARRY_FLAG, (char)(cpu.registers.a < temp_hl));
	cpu.registers.a -= (char)temp_hl;
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_sub_a_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.registers.a = 0;
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(ZERO_FLAG,1);
}

fn void instruction_sub_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,1);
	uint temp_a = cpu.registers.a;
	uint temp_n = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((temp_a & 0x0F) < (temp_n & 0x0F)));
	cpu.set_flag(CARRY_FLAG, (char)(temp_a < temp_n));
	cpu.advance_clocks(4);
	cpu.registers.a -= (char)temp_n;
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_sbc_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	uint carry = cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.a & 0x0F) < (temp_hl & 0x0F) + carry));
	cpu.set_flag(CARRY_FLAG, (char)(cpu.registers.a < temp_hl + carry));
	cpu.registers.a -= (char)(temp_hl + carry);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_sbc_a_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char carry = cpu.get_flag(CARRY_FLAG);
	cpu.registers.a = carry == 0 ? 0x00 : 0xFF;
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG,carry);
	cpu.set_flag(CARRY_FLAG,carry);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_sbc_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp_a = cpu.registers.a;
	uint temp_n = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	uint carry = cpu.get_flag(CARRY_FLAG);
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((temp_a & 0x0F) < (temp_n & 0x0F) + carry));
	cpu.set_flag(CARRY_FLAG, (char)(temp_a < temp_n + carry));
	cpu.advance_clocks(4);
	cpu.registers.a = (char)((int)temp_a - (int)temp_n - (int)carry);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_and_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	cpu.registers.a &= temp_hl;
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,1);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_and_a_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,1);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_and_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,1);
	cpu.advance_clocks(4);
	uint temp_n = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.registers.a &= (char)temp_n;
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_xor_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	cpu.registers.a ^= temp_hl;
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_or_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	cpu.registers.a |= temp_hl;
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_or_a_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}
fn void instruction_or_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.advance_clocks(4);
	cpu.registers.a |= cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
}

fn void instruction_cp_a_mem8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	char temp_hl = cpu.memory.memory_bus_read(cpu.registers.hl, cpu);
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.a & 0x0F) < (temp_hl & 0x0F)));
	cpu.set_flag(CARRY_FLAG, (char)(cpu.registers.a < temp_hl));
	cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == temp_hl));
}

fn void instruction_cp_a_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,1);
	cpu.set_flag(HALF_CARRY_FLAG,0);
	cpu.set_flag(CARRY_FLAG,0);
	cpu.set_flag(ZERO_FLAG,1);
}

fn void instruction_cp_a_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.set_flag(SUBTRACT_FLAG,1);
	uint temp_op = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	uint temp_a = cpu.registers.a;
	cpu.set_flag(HALF_CARRY_FLAG, (char)((temp_a & 0x0F) < (temp_op & 0x0F)));
	cpu.set_flag(CARRY_FLAG, (char)(temp_a < temp_op));
	cpu.set_flag(ZERO_FLAG, (char)(temp_a == temp_op));
	cpu.advance_clocks(4);
}

fn void instruction_ret(Cpu* cpu)
{
	cpu.advance_clocks(4);
	ushort temp = cpu.memory.memory_bus_read(cpu.registers.sp++, cpu);
	cpu.advance_clocks(4);
	temp |= cpu.memory.memory_bus_read(cpu.registers.sp++, cpu) << 8;
	cpu.advance_clocks(4);
	cpu.registers.pc = temp;
	cpu.advance_clocks(4);
}

fn void instruction_reti(Cpu* cpu)
{
	cpu.advance_clocks(4);
	ushort temp = cpu.memory.memory_bus_read(cpu.registers.sp++, cpu);
	cpu.registers.sp&=0xFFFF;
	cpu.advance_clocks(4);
	temp |= cpu.memory.memory_bus_read(cpu.registers.sp++, cpu) << 8;
	cpu.registers.sp&=0xFFFF;
	cpu.advance_clocks(4);
	cpu.registers.pc = temp;
	cpu.advance_clocks(4);
	cpu.master_interrupts_enabled = true;
}

fn void instruction_call_imm16(Cpu* cpu){
	cpu.advance_clocks(4);
	uint temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.advance_clocks(4);
	temp |= ((uint)(cpu.memory.memory_bus_read(cpu.registers.pc++, cpu)) << 8);
	cpu.advance_clocks(4);
	cpu.registers.sp--;
	cpu.advance_clocks(4);
	cpu.memory.memory_bus_write(cpu.registers.sp, cpu.registers.pchi, cpu);
	cpu.advance_clocks(4);
	cpu.registers.sp--;
	cpu.advance_clocks(4);
	cpu.memory.memory_bus_write(cpu.registers.sp, cpu.registers.pclo, cpu);
	cpu.registers.pc = (ushort)temp;
}

fn void instruction_ldh_mem8_imm8_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp = 0xFF00 + (uint)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.advance_clocks(4);
	cpu.memory.memory_bus_write((ushort)temp, cpu.registers.a, cpu);
	cpu.advance_clocks(4);
}

fn void instruction_ldh_mem8_c_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp = 0xFF00 + (uint)cpu.registers.c;
	cpu.memory.memory_bus_write((ushort)temp, cpu.registers.a, cpu);
	cpu.advance_clocks(4);
}

fn void instruction_ld_addr16_a(Cpu* cpu)
{
	cpu.advance_clocks(4);
	ushort temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.advance_clocks(4);
	cpu.registers.pc&=0xFFFF;
	temp |= ((uint)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu)) << 8;
	cpu.advance_clocks(4);
	cpu.registers.pc&=0xFFFF;
	cpu.advance_clocks(4);
	cpu.memory.memory_bus_write((ushort)temp, cpu.registers.a, cpu);
}

fn void instruction_ldh_a_mem8_imm8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	uint temp = 0xFF00 + (uint)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.advance_clocks(4);
	cpu.registers.a = cpu.memory.memory_bus_read((ushort)temp, cpu);
	cpu.advance_clocks(4);
}

fn void instruction_ldh_a_mem8_c(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.registers.a = cpu.memory.memory_bus_read(0xFF00 + cpu.registers.c, cpu);
	cpu.advance_clocks(4);
}

fn void instruction_ld_hl_sp_rel8(Cpu* cpu)
{
	cpu.advance_clocks(4);
	ichar temp = (ichar)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.registers.pc &= 0xFFFF;
	cpu.advance_clocks(4);
	short res = (short)cpu.registers.sp + temp;
	cpu.advance_clocks(4);
	cpu.registers.hl = (ushort)res & 0xFFFF;
	cpu.set_flag(ZERO_FLAG,0);
	cpu.set_flag(SUBTRACT_FLAG,0);
	cpu.set_flag(HALF_CARRY_FLAG,(char)(((cpu.registers.sp & 0xF) + (temp & 0xF)) > 0xF));
	cpu.set_flag(CARRY_FLAG,(char)(((cpu.registers.sp & 0xFF) + (temp & 0xFF)) > 0xFF));
}

fn void instruction_ld_sp_hl(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.registers.sp = cpu.registers.hl;
	cpu.advance_clocks(4);
}

fn void instruction_ld_a_addr16(Cpu* cpu)
{
	cpu.advance_clocks(4);
	ushort temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	cpu.registers.pc&=0xFFFF;
	cpu.advance_clocks(4);
	temp |= ((uint)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu)) << 8;
	cpu.registers.pc&=0xFFFF;
	cpu.advance_clocks(4);
	cpu.registers.a = cpu.memory.memory_bus_read((ushort)temp, cpu);
	cpu.advance_clocks(4);
}

fn void instruction_di(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.master_interrupts_enabled = false;
	cpu.interrupt_enable_ime_delay = 0;
}

fn void instruction_ei(Cpu* cpu)
{
	cpu.advance_clocks(4);
	cpu.interrupt_enable_ime_delay = 1;
}

const Instruction[256] INSTRUCTIONS = {
	{ "NOP"          , 1, &instruction_noop                       }, // 0x00
	{ "LD BC, n16"   , 3, routines::@ld_reg16_imm16("b", "c")     }, // 0x01
	{ "LD (BC), A"   , 1, routines::@ld_mem8_reg8("bc", "a")      }, // 0x02
	{ "INC BC"       , 1, routines::@inc_reg16("bc")              }, // 0x03
	{ "INC B"        , 1, routines::@inc_reg8("b")                }, // 0x04
	{ "DEC B"        , 1, routines::@dec_reg8("b")                }, // 0x05
	{ "LD B, n8"     , 2, routines::@ld_reg8_imm8("b")            }, // 0x06
	{ "RLCA"         , 1, &instruction_rlca                       }, // 0x07
	{ "LD (a16), SP" , 3, routines::@ld_addr16_reg16("sp")        }, // 0x08
	{ "ADD HL, BC"   , 1, routines::@add_hl_reg16("bc")           }, // 0x09
	{ "LD A, (BC)"   , 1, routines::@ld_reg8_mem8("bc","a")       }, // 0x0A
	{ "DEC BC"       , 1, routines::@dec_reg16("bc")              }, // 0x0B
	{ "INC C"        , 1, routines::@inc_reg8("c")                }, // 0x0C
	{ "DEC C"        , 1, routines::@dec_reg8("c")                }, // 0x0D
	{ "LD C, n8"     , 2, routines::@ld_reg8_imm8("c")            }, // 0x0E
	{ "RRCA"         , 1, &instruction_rrca                       }, // 0x0F
	{ "STOP n8"      , 2, &instruction_stop                       }, // 0x10
	{ "LD DE, n16"   , 3, routines::@ld_reg16_imm16("d", "e")     }, // 0x11
	{ "LD (DE), A"   , 1, routines::@ld_mem8_reg8("de", "a")      }, // 0x12
	{ "INC DE"       , 1, routines::@inc_reg16("de")              }, // 0x13
	{ "INC D"        , 1, routines::@inc_reg8("d")                }, // 0x14
	{ "DEC D"        , 1, routines::@dec_reg8("d")                }, // 0x15
	{ "LD D, n8"     , 2, routines::@ld_reg8_imm8("d")            }, // 0x16
	{ "RLA"          , 1, &instruction_rla                        }, // 0x17
	{ "JR e8"        , 2, &instruction_jr_rel8                    }, // 0x18
	{ "ADD HL, DE"   , 1, routines::@add_hl_reg16("de")           }, // 0x19
	{ "LD A, (DE)"   , 1, routines::@ld_reg8_mem8("de","a")       }, // 0x1A
	{ "DEC DE"       , 1, routines::@dec_reg16("de")              }, // 0x1B
	{ "INC E"        , 1, routines::@inc_reg8("e")                }, // 0x1C
	{ "DEC E"        , 1, routines::@dec_reg8("e")                }, // 0x1D
	{ "LD E, n8"     , 2, routines::@ld_reg8_imm8("e")            }, // 0x1E
	{ "RRA"          , 1, &instruction_rra                        }, // 0x1F
	{ "JR NZ, e8"    , 2, routines::@jr_cond_rel8("Z", 0)         }, // 0x20
	{ "LD HL, n16"   , 3, routines::@ld_reg16_imm16("h", "l")     }, // 0x21
	{ "LD (HL+), A"  , 1, routines::@ldi_mem8_reg8("hl", "a")     }, // 0x22
	{ "INC HL"       , 1, routines::@inc_reg16("hl")              }, // 0x23
	{ "INC H"        , 1, routines::@inc_reg8("h")                }, // 0x24
	{ "DEC H"        , 1, routines::@dec_reg8("h")                }, // 0x25
	{ "LD H, n8"     , 2, routines::@ld_reg8_imm8("h")            }, // 0x26
	{ "DAA"          , 1, &instruction_daa                        }, // 0x27
	{ "JR Z, e8"     , 2, routines::@jr_cond_rel8("Z", 1)         }, // 0x28
	{ "ADD HL, HL"   , 1, &instruction_add_hl_hl                  }, // 0x29
	{ "LD A, (HL+)"  , 1, routines::@ldi_reg8_mem8("hl", "a")     }, // 0x2A
	{ "DEC HL"       , 1, routines::@dec_reg16("hl")              }, // 0x2B
	{ "INC L"        , 1, routines::@inc_reg8("l")                }, // 0x2C
	{ "DEC L"        , 1, routines::@dec_reg8("l")                }, // 0x2D
	{ "LD L, n8"     , 2, routines::@ld_reg8_imm8("l")            }, // 0x2E
	{ "CPL"          , 1, &instruction_cpl                        }, // 0x2F
	{ "JR NC, e8"    , 2, routines::@jr_cond_rel8("C", 0)         }, // 0x30
	{ "LD SP, n16"   , 3, routines::@ld_reg16_imm16("sph", "spl") }, // 0x31
	{ "LD (HL-), A"  , 1, routines::@ldd_mem8_reg8("hl", "a")     }, // 0x32
	{ "INC SP"       , 1, routines::@inc_reg16("sp")              }, // 0x33
	{ "INC (HL)"     , 1, routines::@inc_mem8("hl")               }, // 0x34
	{ "DEC (HL)"     , 1, routines::@dec_mem8("hl")               }, // 0x35
	{ "LD (HL), n8"  , 2, routines::@ld_mem8_imm8("hl")           }, // 0x36
	{ "SCF"          , 1, &instruction_scf                        }, // 0x37
	{ "JR C, e8"     , 2, routines::@jr_cond_rel8("C", 1)         }, // 0x38
	{ "ADD HL, SP"   , 1, routines::@add_hl_reg16("sp")           }, // 0x39
	{ "LD A, (HL-)"  , 1, routines::@ldd_reg8_mem8("hl", "a")     }, // 0x3A
	{ "DEC SP"       , 1, routines::@dec_reg16("sp")              }, // 0x3B
	{ "INC A"        , 1, routines::@inc_reg8("a")                }, // 0x3C
	{ "DEC A"        , 1, routines::@dec_reg8("a")                }, // 0x3D
	{ "LD A, n8"     , 2, routines::@ld_reg8_imm8("a")            }, // 0x3E
	{ "CCF"          , 1, &instruction_ccf                        }, // 0x3F
	{ "LD B, B"      , 1, routines::@ld_reg8_reg8("b","b")        }, // 0x40
	{ "LD B, C"      , 1, routines::@ld_reg8_reg8("b","c")        }, // 0x41
	{ "LD B, D"      , 1, routines::@ld_reg8_reg8("b","d")        }, // 0x42
	{ "LD B, E"      , 1, routines::@ld_reg8_reg8("b","e")        }, // 0x43
	{ "LD B, H"      , 1, routines::@ld_reg8_reg8("b","h")        }, // 0x44
	{ "LD B, L"      , 1, routines::@ld_reg8_reg8("b","l")        }, // 0x45
	{ "LD B, (HL)"   , 1, routines::@ld_reg8_mem8("hl", "b")      }, // 0x46
	{ "LD B, A"      , 1, routines::@ld_reg8_reg8("b","a")        }, // 0x47
	{ "LD C, B"      , 1, routines::@ld_reg8_reg8("c","b")        }, // 0x48
	{ "LD C, C"      , 1, routines::@ld_reg8_reg8("c","c")        }, // 0x49
	{ "LD C, D"      , 1, routines::@ld_reg8_reg8("c","d")        }, // 0x4A
	{ "LD C, E"      , 1, routines::@ld_reg8_reg8("c","e")        }, // 0x4B
	{ "LD C, H"      , 1, routines::@ld_reg8_reg8("c","h")        }, // 0x4C
	{ "LD C, L"      , 1, routines::@ld_reg8_reg8("c","l")        }, // 0x4D
	{ "LD C, (HL)"   , 1, routines::@ld_reg8_mem8("hl", "c")      }, // 0x4E
	{ "LD C, A"      , 1, routines::@ld_reg8_reg8("c","a")        }, // 0x4F
	{ "LD D, B"      , 1, routines::@ld_reg8_reg8("d","b")        }, // 0x50
	{ "LD D, C"      , 1, routines::@ld_reg8_reg8("d","c")        }, // 0x51
	{ "LD D, D"      , 1, routines::@ld_reg8_reg8("d","d")        }, // 0x52
	{ "LD D, E"      , 1, routines::@ld_reg8_reg8("d","e")        }, // 0x53
	{ "LD D, H"      , 1, routines::@ld_reg8_reg8("d","h")        }, // 0x54
	{ "LD D, L"      , 1, routines::@ld_reg8_reg8("d","l")        }, // 0x55
	{ "LD D, (HL)"   , 1, routines::@ld_reg8_mem8("hl", "d")      }, // 0x56
	{ "LD D, A"      , 1, routines::@ld_reg8_reg8("d","a")        }, // 0x57
	{ "LD E, B"      , 1, routines::@ld_reg8_reg8("e","b")        }, // 0x58
	{ "LD E, C"      , 1, routines::@ld_reg8_reg8("e","c")        }, // 0x59
	{ "LD E, D"      , 1, routines::@ld_reg8_reg8("e","d")        }, // 0x5A
	{ "LD E, E"      , 1, routines::@ld_reg8_reg8("e","e")        }, // 0x5B
	{ "LD E, H"      , 1, routines::@ld_reg8_reg8("e","h")        }, // 0x5C
	{ "LD E, L"      , 1, routines::@ld_reg8_reg8("e","l")        }, // 0x5D
	{ "LD E, (HL)"   , 1, routines::@ld_reg8_mem8("hl", "e")      }, // 0x5E
	{ "LD E, A"      , 1, routines::@ld_reg8_reg8("e","a")        }, // 0x5F
	{ "LD H, B"      , 1, routines::@ld_reg8_reg8("h","b")        }, // 0x60
	{ "LD H, C"      , 1, routines::@ld_reg8_reg8("h","c")        }, // 0x61
	{ "LD H, D"      , 1, routines::@ld_reg8_reg8("h","d")        }, // 0x62
	{ "LD H, E"      , 1, routines::@ld_reg8_reg8("h","e")        }, // 0x63
	{ "LD H, H"      , 1, routines::@ld_reg8_reg8("h","h")        }, // 0x64
	{ "LD H, L"      , 1, routines::@ld_reg8_reg8("h","l")        }, // 0x65
	{ "LD H, (HL)"   , 1, routines::@ld_reg8_mem8("hl", "h")      }, // 0x66
	{ "LD H, A"      , 1, routines::@ld_reg8_reg8("h","a")        }, // 0x67
	{ "LD L, B"      , 1, routines::@ld_reg8_reg8("l","b")        }, // 0x68
	{ "LD L, C"      , 1, routines::@ld_reg8_reg8("l","c")        }, // 0x69
	{ "LD L, D"      , 1, routines::@ld_reg8_reg8("l","d")        }, // 0x6A
	{ "LD L, E"      , 1, routines::@ld_reg8_reg8("l","e")        }, // 0x6B
	{ "LD L, H"      , 1, routines::@ld_reg8_reg8("l","h")        }, // 0x6C
	{ "LD L, L"      , 1, routines::@ld_reg8_reg8("l","l")        }, // 0x6D
	{ "LD L, (HL)"   , 1, routines::@ld_reg8_mem8("hl", "l")      }, // 0x6E
	{ "LD L, A"      , 1, routines::@ld_reg8_reg8("l","a")        }, // 0x6F
	{ "LD (HL), B"   , 1, routines::@ld_mem8_reg8("hl", "b")      }, // 0x70
	{ "LD (HL), C"   , 1, routines::@ld_mem8_reg8("hl", "c")      }, // 0x71
	{ "LD (HL), D"   , 1, routines::@ld_mem8_reg8("hl", "d")      }, // 0x72
	{ "LD (HL), E"   , 1, routines::@ld_mem8_reg8("hl", "e")      }, // 0x73
	{ "LD (HL), H"   , 1, routines::@ld_mem8_reg8("hl", "h")      }, // 0x74
	{ "LD (HL), L"   , 1, routines::@ld_mem8_reg8("hl", "l")      }, // 0x75
	{ "HALT"         , 1, &instruction_halt                       }, // 0x76
	{ "LD (HL), A"   , 1, routines::@ld_mem8_reg8("hl", "a")      }, // 0x77
	{ "LD A, B"      , 1, routines::@ld_reg8_reg8("a","b")        }, // 0x78
	{ "LD A, C"      , 1, routines::@ld_reg8_reg8("a","c")        }, // 0x79
	{ "LD A, D"      , 1, routines::@ld_reg8_reg8("a","d")        }, // 0x7A
	{ "LD A, E"      , 1, routines::@ld_reg8_reg8("a","e")        }, // 0x7B
	{ "LD A, H"      , 1, routines::@ld_reg8_reg8("a","h")        }, // 0x7C
	{ "LD A, L"      , 1, routines::@ld_reg8_reg8("a","l")        }, // 0x7D
	{ "LD A, (HL)"   , 1, routines::@ld_reg8_mem8("hl", "a")      }, // 0x7E
	{ "LD A, A"      , 1, routines::@ld_reg8_reg8("a","a")        }, // 0x7F
	{ "ADD A, B"     , 1, routines::@add_a_reg8("b")              }, // 0x80
	{ "ADD A, C"     , 1, routines::@add_a_reg8("c")              }, // 0x81
	{ "ADD A, D"     , 1, routines::@add_a_reg8("d")              }, // 0x82
	{ "ADD A, E"     , 1, routines::@add_a_reg8("e")              }, // 0x83
	{ "ADD A, H"     , 1, routines::@add_a_reg8("h")              }, // 0x84
	{ "ADD A, L"     , 1, routines::@add_a_reg8("l")              }, // 0x85
	{ "ADD A, (HL)"  , 1, &instruction_add_a_mem8                 }, // 0x86
	{ "ADD A, A"     , 1, &instruction_add_a_a                    }, // 0x87
	{ "ADC A, B"     , 1, routines::@adc_a_reg8("b")              }, // 0x88
	{ "ADC A, C"     , 1, routines::@adc_a_reg8("c")              }, // 0x89
	{ "ADC A, D"     , 1, routines::@adc_a_reg8("d")              }, // 0x8A
	{ "ADC A, E"     , 1, routines::@adc_a_reg8("e")              }, // 0x8B
	{ "ADC A, H"     , 1, routines::@adc_a_reg8("h")              }, // 0x8C
	{ "ADC A, L"     , 1, routines::@adc_a_reg8("l")              }, // 0x8D
	{ "ADC A, (HL)"  , 1, &instruction_adc_a_mem8                 }, // 0x8E
	{ "ADC A, A"     , 1, &instruction_adc_a_a                    }, // 0x8F
	{ "SUB A, B"     , 1, routines::@sub_a_reg8("b")              }, // 0x90
	{ "SUB A, C"     , 1, routines::@sub_a_reg8("c")              }, // 0x91
	{ "SUB A, D"     , 1, routines::@sub_a_reg8("d")              }, // 0x92
	{ "SUB A, E"     , 1, routines::@sub_a_reg8("e")              }, // 0x93
	{ "SUB A, H"     , 1, routines::@sub_a_reg8("h")              }, // 0x94
	{ "SUB A, L"     , 1, routines::@sub_a_reg8("l")              }, // 0x95
	{ "SUB A, (HL)"  , 1, &instruction_sub_a_mem8                 }, // 0x96
	{ "SUB A, A"     , 1, &instruction_sub_a_a                    }, // 0x97
	{ "SBC A, B"     , 1, routines::@sbc_a_reg8("b")              }, // 0x98
	{ "SBC A, C"     , 1, routines::@sbc_a_reg8("c")              }, // 0x99
	{ "SBC A, D"     , 1, routines::@sbc_a_reg8("d")              }, // 0x9A
	{ "SBC A, E"     , 1, routines::@sbc_a_reg8("e")              }, // 0x9B
	{ "SBC A, H"     , 1, routines::@sbc_a_reg8("h")              }, // 0x9C
	{ "SBC A, L"     , 1, routines::@sbc_a_reg8("l")              }, // 0x9D
	{ "SBC A, (HL)"  , 1, &instruction_sbc_a_mem8                 }, // 0x9E
	{ "SBC A, A"     , 1, &instruction_sbc_a_a                    }, // 0x9F
	{ "AND A, B"     , 1, routines::@and_a_reg8("b")              }, // 0xA0
	{ "AND A, C"     , 1, routines::@and_a_reg8("c")              }, // 0xA1
	{ "AND A, D"     , 1, routines::@and_a_reg8("d")              }, // 0xA2
	{ "AND A, E"     , 1, routines::@and_a_reg8("e")              }, // 0xA3
	{ "AND A, H"     , 1, routines::@and_a_reg8("h")              }, // 0xA4
	{ "AND A, L"     , 1, routines::@and_a_reg8("l")              }, // 0xA5
	{ "AND A, (HL)"  , 1, &instruction_and_a_mem8                 }, // 0xA6
	{ "AND A, A"     , 1, &instruction_and_a_a                    }, // 0xA7
	{ "XOR A, B"     , 1, routines::@xor_a_reg8("b")              }, // 0xA8
	{ "XOR A, C"     , 1, routines::@xor_a_reg8("c")              }, // 0xA9
	{ "XOR A, D"     , 1, routines::@xor_a_reg8("d")              }, // 0xAA
	{ "XOR A, E"     , 1, routines::@xor_a_reg8("e")              }, // 0xAB
	{ "XOR A, H"     , 1, routines::@xor_a_reg8("h")              }, // 0xAC
	{ "XOR A, L"     , 1, routines::@xor_a_reg8("l")              }, // 0xAD
	{ "XOR A, (HL)"  , 1, &instruction_xor_a_mem8                 }, // 0xAE
	{ "XOR A, A"     , 1, &instruction_xor_a                      }, // 0xAF
	{ "OR A, B"      , 1, routines::@or_a_reg8("b")               }, // 0xB0
	{ "OR A, C"      , 1, routines::@or_a_reg8("c")               }, // 0xB1
	{ "OR A, D"      , 1, routines::@or_a_reg8("d")               }, // 0xB2
	{ "OR A, E"      , 1, routines::@or_a_reg8("e")               }, // 0xB3
	{ "OR A, H"      , 1, routines::@or_a_reg8("h")               }, // 0xB4
	{ "OR A, L"      , 1, routines::@or_a_reg8("l")               }, // 0xB5
	{ "OR A, (HL)"   , 1, &instruction_or_a_mem8                  }, // 0xB6
	{ "OR A, A"      , 1, &instruction_or_a_a                     }, // 0xB7
	{ "CP A, B"      , 1, routines::@cp_a_reg8("b")               }, // 0xB8
	{ "CP A, C"      , 1, routines::@cp_a_reg8("c")               }, // 0xB9
	{ "CP A, D"      , 1, routines::@cp_a_reg8("d")               }, // 0xBA
	{ "CP A, E"      , 1, routines::@cp_a_reg8("e")               }, // 0xBB
	{ "CP A, H"      , 1, routines::@cp_a_reg8("h")               }, // 0xBC
	{ "CP A, L"      , 1, routines::@cp_a_reg8("l")               }, // 0xBD
	{ "CP A, (HL)"   , 1, &instruction_cp_a_mem8                  }, // 0xBE
	{ "CP A, A"      , 1, &instruction_cp_a_a                     }, // 0xBF
	{ "RET NZ"       , 1, routines::@ret_cond("Z", 0)             }, // 0xC0
	{ "POP BC"       , 1, routines::@pop_reg16("b", "c")          }, // 0xC1
	{ "JP NZ, a16"   , 3, routines::@jp_cond_imm16("Z", 0)        }, // 0xC2
	{ "JP a16"       , 3, &instruction_jp_imm16                   }, // 0xC3
	{ "CALL NZ, a16" , 3, routines::@call_cond_imm16("Z", 0)      }, // 0xC4
	{ "PUSH BC"      , 1, routines::@push_reg16("b", "c")         }, // 0xC5
	{ "ADD A, n8"    , 2, &instruction_add_a_imm8                 }, // 0xC6
	{ "RST $00"      , 1, routines::@rst_vector(0x0000)           }, // 0xC7
	{ "RET Z"        , 1, routines::@ret_cond("Z", 1)             }, // 0xC8
	{ "RET"          , 1, &instruction_ret                        }, // 0xC9
	{ "JP Z, a16"    , 3, routines::@jp_cond_imm16("Z", 1)        }, // 0xCA
	{ "PREFIX"       , 1, null                                    }, // 0xCB
	{ "CALL Z, a16"  , 3, routines::@call_cond_imm16("Z", 1)      }, // 0xCC
	{ "CALL a16"     , 3, &instruction_call_imm16                 }, // 0xCD
	{ "ADC A, n8"    , 2, &instruction_adc_a_imm8                 }, // 0xCE
	{ "RST $08"      , 1, routines::@rst_vector(0x0008)           }, // 0xCF
	{ "RET NC"       , 1, routines::@ret_cond("C", 0)             }, // 0xD0
	{ "POP DE"       , 1, routines::@pop_reg16("d", "e")          }, // 0xD1
	{ "JP NC, a16"   , 3, routines::@jp_cond_imm16("C", 0)        }, // 0xD2
	{ "ILLEGAL_D3"   , 1, null                                    }, // 0xD3
	{ "CALL NC, a16" , 3, routines::@call_cond_imm16("C", 0)      }, // 0xD4
	{ "PUSH DE"      , 1, routines::@push_reg16("d", "e")         }, // 0xD5
	{ "SUB A, n8"    , 2, &instruction_sub_a_imm8                 }, // 0xD6
	{ "RST $10"      , 1, routines::@rst_vector(0x0010)           }, // 0xD7
	{ "RET C"        , 1, routines::@ret_cond("C", 1)             }, // 0xD8
	{ "RETI"         , 1, &instruction_reti                       }, // 0xD9
	{ "JP C, a16"    , 3, routines::@jp_cond_imm16("C", 1)        }, // 0xDA
	{ "ILLEGAL_DB"   , 1, null                                    }, // 0xDB
	{ "CALL C, a16"  , 3, routines::@call_cond_imm16("C", 1)      }, // 0xDC
	{ "ILLEGAL_DD"   , 1, null                                    }, // 0xDD
	{ "SBC A, n8"    , 2, &instruction_sbc_a_imm8                 }, // 0xDE
	{ "RST $18"      , 1, routines::@rst_vector(0x0018)           }, // 0xDF
	{ "LDH (a8), A"  , 2, &instruction_ldh_mem8_imm8_a            }, // 0xE0
	{ "POP HL"       , 1, routines::@pop_reg16("h", "l")          }, // 0xE1
	{ "LDH (C), A"   , 1, &instruction_ldh_mem8_c_a               }, // 0xE2
	{ "ILLEGAL_E3"   , 1, null                                    }, // 0xE3
	{ "ILLEGAL_E4"   , 1, null                                    }, // 0xE4
	{ "PUSH HL"      , 1, routines::@push_reg16("h", "l")         }, // 0xE5
	{ "AND A, n8"    , 2, &instruction_and_a_imm8                 }, // 0xE6
	{ "RST $20"      , 1, routines::@rst_vector(0x0020)           }, // 0xE7
	{ "ADD SP, e8"   , 2, &instruction_add_sp_rel8                }, // 0xE8
	{ "JP HL"        , 1, &instruction_jp_hl                      }, // 0xE9
	{ "LD (a16), A"  , 3, &instruction_ld_addr16_a                }, // 0xEA
	{ "ILLEGAL_EB"   , 1, null                                    }, // 0xEB
	{ "ILLEGAL_EC"   , 1, null                                    }, // 0xEC
	{ "ILLEGAL_ED"   , 1, null                                    }, // 0xED
	{ "XOR A, n8"    , 2, &instruction_xor_a_imm8                 }, // 0xEE
	{ "RST $28"      , 1, routines::@rst_vector(0x0028)           }, // 0xEF
	{ "LDH A, (a8)"  , 2, &instruction_ldh_a_mem8_imm8            }, // 0xF0
	{ "POP AF"       , 1, routines::@pop_reg16("a", "f")          }, // 0xF1
	{ "LDH A, (C)"   , 1, &instruction_ldh_a_mem8_c               }, // 0xF2
	{ "DI"           , 1, &instruction_di                         }, // 0xF3
	{ "ILLEGAL_F4"   , 1, null                                    }, // 0xF4
	{ "PUSH AF"      , 1, routines::@push_reg16("a", "f")         }, // 0xF5
	{ "OR A, n8"     , 2, &instruction_or_a_imm8                  }, // 0xF6
	{ "RST $30"      , 1, routines::@rst_vector(0x0030)           }, // 0xF7
	{ "LD HL, SP+e8" , 2, &instruction_ld_hl_sp_rel8              }, // 0xF8
	{ "LD SP, HL"    , 1, &instruction_ld_sp_hl                   }, // 0xF9
	{ "LD A, (a16)"  , 3, &instruction_ld_a_addr16                }, // 0xFA
	{ "EI"           , 1, &instruction_ei                         }, // 0xFB
	{ "ILLEGAL_FC"   , 1, null                                    }, // 0xFC
	{ "ILLEGAL_FD"   , 1, null                                    }, // 0xFD
	{ "CP A, n8"     , 2, &instruction_cp_a_imm8                  }, // 0xFE
	{ "RST $38"      , 1, routines::@rst_vector(0x0038)           }, // 0xFF
};

