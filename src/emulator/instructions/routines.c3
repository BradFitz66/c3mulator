<*
Contains macros for implementing various CPU instructions for the emulator.

These help shorten the code by allowing us to avoid having to write a function for each instruction variation (i.e. ld_a_b, ld_a_c, etc.)
For example, inc_a becomes @inc_reg8("a")

There's still some instructions that are implemented in individual functions, those can be found in instructions.c3
*>
module emulator::instructions::routines;
import std::io;
import emulator::cpu;
import emulator::memory;





macro InstructionExecute @inc_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.$eval($reg) & 0xF) == 0xF));
		cpu.registers.$eval($reg)++;
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg) == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @inc_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char temp = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, (char)((temp & 0xF) == 0xF
		));
		temp = (char)(temp + 1);
		cpu.set_flag(ZERO_FLAG, (char)(temp == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), temp, cpu);
	};
}



macro InstructionExecute @inc_reg16($reg)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg)++;
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @dec_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 1);
		cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.$eval($reg) & 0xF) == 0));
		cpu.registers.$eval($reg)--;
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg) == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @dec_reg16($reg)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg)--;
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @dec_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char temp = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 1);
		cpu.set_flag(HALF_CARRY_FLAG, (char)((temp & 0xF) == 0));
		temp = (char)(temp - 1);
		cpu.set_flag(ZERO_FLAG, (char)(temp == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), temp, cpu);
	};
}

macro InstructionExecute @add_hl_reg16($reg){
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		uint temp = cpu.registers.hl + cpu.registers.$eval($reg);
		cpu.set_flag(CARRY_FLAG, (char)(temp > 0xFFFF));
		bool hc = ((cpu.registers.hl & 0x0FFF) + (cpu.registers.$eval($reg) & 0x0FFF)) > 0x0FFF;
		cpu.set_flag(HALF_CARRY_FLAG, (char)hc);
		cpu.advance_clocks(4);
		cpu.registers.hl = (ushort)(temp & 0xFFFF);
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @add_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		uint temp = cpu.registers.a;
		cpu.set_flag(HALF_CARRY_FLAG, (char)(((temp & 0xF) + ((int)cpu.registers.$eval($reg) & 0xF)) > 0xF));
		cpu.registers.a += cpu.registers.$eval($reg);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
		cpu.set_flag(CARRY_FLAG, (char)(temp > cpu.registers.a));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @adc_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		char carry = cpu.get_flag(CARRY_FLAG);
		int temp = cpu.registers.a + cpu.registers.$eval($reg) + carry;
		bool hc = (((cpu.registers.a & 0xF) + (cpu.registers.$eval($reg) & 0xF)) + carry) > 0xF;
		cpu.set_flag(HALF_CARRY_FLAG, (char)hc);
		cpu.set_flag(CARRY_FLAG, (char)(temp > 0xFF));
		temp &= 0xFF;
		cpu.registers.a = (char)temp;
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @sub_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 1);
		uint temp = cpu.registers.a;
		cpu.set_flag(HALF_CARRY_FLAG, (char)((temp & 0xF) < (cpu.registers.$eval($reg) & 0xF)));
		cpu.set_flag(CARRY_FLAG, (char)((int)cpu.registers.a < (int)cpu.registers.$eval($reg)));
		cpu.registers.a -= cpu.registers.$eval($reg);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @sbc_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		uint temp_a = cpu.registers.a;
		uint temp_reg = cpu.registers.$eval($reg);
		uint carry = cpu.get_flag(CARRY_FLAG);
		cpu.set_flag(SUBTRACT_FLAG, 1);
		cpu.set_flag(HALF_CARRY_FLAG, (char)((temp_a & 0x0F) < (temp_reg & 0x0F) + carry));
		cpu.set_flag(CARRY_FLAG, (char)(temp_a < temp_reg + carry));
		cpu.registers.a = (char)((int)temp_a - (int)temp_reg - (int)carry);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
		cpu.advance_clocks(4);
	};
}


macro InstructionExecute @and_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(HALF_CARRY_FLAG, 1);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, 0);
		cpu.registers.a &= cpu.registers.$eval($reg);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @xor_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, 0);
		cpu.registers.a ^= cpu.registers.$eval($reg);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @or_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, 0);
		cpu.registers.a |= cpu.registers.$eval($reg);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.a == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @cp_a_reg8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 1);
		cpu.set_flag(HALF_CARRY_FLAG, (char)((cpu.registers.a & 0xF) < (cpu.registers.$eval($reg) & 0xF)));
		cpu.set_flag(CARRY_FLAG, (char)((uint)cpu.registers.a < (uint)cpu.registers.$eval($reg)));
		cpu.set_flag(ZERO_FLAG, (char)((cpu.registers.a == cpu.registers.$eval($reg))));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @rst_vector($addr)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.sp--;
		cpu.registers.sp &= 0xFFFF;
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.sp, cpu.registers.pchi, cpu);
		cpu.advance_clocks(4);
		cpu.registers.sp--;
		cpu.registers.sp &= 0xFFFF;
		cpu.memory.memory_bus_write(cpu.registers.sp, cpu.registers.pclo, cpu);
		cpu.registers.pc = ($addr);
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @call_cond_imm16($flag, $cond)
{
	return fn void(Cpu* cpu) {
		int flag_val = cpu.get_flag($eval($flag));
		bool condition_met = (flag_val == $cond);
		cpu.advance_clocks(4);
		uint temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.advance_clocks(4);
		temp |= ((uint)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu)) << 8;
		cpu.advance_clocks(4);
		if (condition_met) {
			cpu.advance_clocks(4);
			cpu.registers.sp--;
			cpu.memory.memory_bus_write( cpu.registers.sp, cpu.registers.pchi, cpu);
			cpu.advance_clocks(4);
			cpu.registers.sp--;
			cpu.memory.memory_bus_write( cpu.registers.sp, cpu.registers.pclo, cpu);
			cpu.advance_clocks(4);
			cpu.registers.pc = (ushort)temp;
		}
	};
}

macro InstructionExecute @ret_cond($flag, $cond)
{
	return fn void(Cpu* cpu) {
		int flag_val = cpu.get_flag($eval($flag));
		bool condition_met = (flag_val == $cond);
		cpu.advance_clocks(4);
		cpu.advance_clocks(4);
		if (condition_met) {
			uint temp = cpu.memory.memory_bus_read(cpu.registers.sp++, cpu);
			cpu.registers.sp &= 0xFFFF;
			cpu.advance_clocks(4);
			temp |= ((uint)cpu.memory.memory_bus_read(cpu.registers.sp++, cpu)) << 8;
			cpu.registers.sp &= 0xFFFF;
			cpu.advance_clocks(4);
			cpu.registers.pc = (ushort)temp;
			cpu.advance_clocks(4);
		}
	};
}

macro InstructionExecute @jp_cond_imm16($flag, $cond)
{
	return fn void(Cpu* cpu) {
		int flag_val = cpu.get_flag($eval($flag));
		bool condition_met = (flag_val == $cond);
		cpu.advance_clocks(4);
		uint temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.advance_clocks(4);
		temp |= ((uint)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu)) << 8;
		cpu.advance_clocks(4);
		if (condition_met) {
			cpu.registers.pc = (ushort)temp;
			cpu.advance_clocks(4);
		}
	};
}

macro InstructionExecute @jr_cond_rel8($flag, $cond)
{
	return fn void(Cpu* cpu) {
		int flag_val = cpu.get_flag($eval($flag));
		bool condition_met = (flag_val == $cond);
		cpu.advance_clocks(4);
		if (condition_met) {
			char temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
			cpu.advance_clocks(4);
			cpu.registers.pc = (ushort)(cpu.registers.pc + (ichar)temp);
			cpu.advance_clocks(4);
		}
		else {
			cpu.registers.pc++;
			cpu.advance_clocks(4);
		}
	};
}

macro InstructionExecute @push_reg16($reg_hi, $reg_lo)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.sp--;
		cpu.registers.sp &= 0xFFFF;
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write( cpu.registers.sp, cpu.registers.$eval($reg_hi), cpu);
		cpu.advance_clocks(4);
		cpu.registers.sp--;
		cpu.registers.sp &= 0xFFFF;
		cpu.memory.memory_bus_write( cpu.registers.sp, cpu.registers.$eval($reg_lo), cpu);
		cpu.advance_clocks(4);
	};
}


macro InstructionExecute @pop_reg16($reg_hi, $reg_lo)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg_lo) = cpu.memory.memory_bus_read(cpu.registers.sp++, cpu);
		cpu.registers.sp &= 0xFFFF;
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg_hi) = cpu.memory.memory_bus_read(cpu.registers.sp++, cpu);
		cpu.registers.sp &= 0xFFFF;
		cpu.advance_clocks(4);
		$if ($reg_lo == "f"):
			cpu.registers.$eval($reg_lo) &= 0xF0;
		$endif
	};
}


macro InstructionExecute @ld_reg8_imm8($reg)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg) = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @ld_reg16_imm16($reghi, $reglo)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reglo) = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.advance_clocks(4);
		cpu.registers.$eval($reghi) = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @ld_mem8_reg8($reg16, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write( cpu.registers.$eval($reg16), cpu.registers.$eval($reg8), cpu);
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @ld_reg8_mem8($reg16, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
	};
}



macro InstructionExecute @ld_reg8_reg8($reg_dst, $reg_src)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks( 4);
		$if $reg_dst != $reg_src:
			cpu.registers.$eval($reg_dst) = cpu.registers.$eval($reg_src);
		$endif
	};
}


macro InstructionExecute @ld_addr16_reg16($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		ushort temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.advance_clocks(4);
		temp |= ((ushort)cpu.memory.memory_bus_read(cpu.registers.pc++, cpu)) << 8;
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write( temp++, (char)(cpu.registers.$eval($reg16) & 0xFF), cpu);
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write( temp, (char)((cpu.registers.$eval($reg16) & 0xFF00) >> 8), cpu);
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @ld_mem8_imm8($reg16){
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char temp = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), temp, cpu);
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @ldd_mem8_reg8($reg16, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write( cpu.registers.$eval($reg16), cpu.registers.$eval($reg8), cpu);
		cpu.advance_clocks( 4);
		cpu.registers.$eval($reg16) = (cpu.registers.$eval($reg16) - 1) & 0xFFFF;
	};
}

macro InstructionExecute @ldi_mem8_reg8($reg16, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write( cpu.registers.$eval($reg16), cpu.registers.$eval($reg8), cpu);
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg16) = (cpu.registers.$eval($reg16) + 1) & 0xFFFF;
	};
}

macro InstructionExecute @ldd_reg8_mem8($reg16, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg16) = (cpu.registers.$eval($reg16) - 1) & 0xFFFF;
	};
}

macro InstructionExecute @ldi_reg8_mem8($reg16, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg16) = (cpu.registers.$eval($reg16) + 1) & 0xFFFF;
	};
}

macro InstructionExecute @rlc_reg8($reg8)
{
	return fn void(Cpu* cpu) {
		char value = cpu.registers.$eval($reg8);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x80) != 0));
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = (cpu.registers.$eval($reg8) << 1) | cpu.get_flag(CARRY_FLAG);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));
	};
}

macro InstructionExecute @rlc_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x80) != 0));
		value = (value << 1) | cpu.get_flag(CARRY_FLAG);
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}

macro InstructionExecute @rrc_reg8($reg8)
{
	return fn void(Cpu* cpu) {
		char value = cpu.registers.$eval($reg8);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x01) != 0));
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = (cpu.registers.$eval($reg8) >> 1) | (cpu.get_flag(CARRY_FLAG) << 7);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));
	};
}

macro InstructionExecute @rrc_mem8($reg16){
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x01) != 0));
		value = (value >> 1) | (cpu.get_flag(CARRY_FLAG) << 7);
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}

	
macro InstructionExecute @rl_reg8($reg8)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		uint value = cpu.get_flag(CARRY_FLAG);
		cpu.set_flag(CARRY_FLAG, (char)((cpu.registers.$eval($reg8) & 0x80) != 0));
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = (cpu.registers.$eval($reg8) << 1) | (char)value;
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));
	};
}

macro InstructionExecute @rl_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		uint value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		uint carry = cpu.get_flag(CARRY_FLAG);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x80) != 0));
		value = ((value << 1) | carry) & 0xFF;
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), (char)value, cpu);
	};
}

macro InstructionExecute @rr_reg8($reg8)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		uint value = cpu.get_flag(CARRY_FLAG);
		cpu.set_flag(CARRY_FLAG, (char)((cpu.registers.$eval($reg8) & 0x01) != 0));
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = (char)((cpu.registers.$eval($reg8) >> 1) | (value << 7));
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));
	};
}

macro InstructionExecute @rr_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		uint value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		uint carry = cpu.get_flag(CARRY_FLAG);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x01) != 0));
		value = ((value >> 1) | (carry << 7)) & 0xFF;
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), (char)value, cpu);
	};
}

macro InstructionExecute @sla_reg8($reg8)
{
	return fn void(Cpu* cpu) {
		char value = cpu.registers.$eval($reg8);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x80) != 0));
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = (cpu.registers.$eval($reg8) << 1);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));
	};
}

macro InstructionExecute @sla_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x80) != 0));
		value = (value << 1);
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}

macro InstructionExecute @sra_reg8($reg8)
{
	return fn void(Cpu* cpu) {
		char value = cpu.registers.$eval($reg8);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x01) != 0));
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = (cpu.registers.$eval($reg8) & 0x80) | (cpu.registers.$eval($reg8) >> 1);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));
	};
}

macro InstructionExecute @sra_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x01) != 0));
		value = (value >> 1) | (value & 0x80);
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}

macro InstructionExecute @swap_reg8($reg8){
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, 0);
		cpu.registers.$eval($reg8) = (cpu.registers.$eval($reg8) >> 4)  | (cpu.registers.$eval($reg8) << 4);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));
		cpu.advance_clocks(4);
	};
}
macro InstructionExecute @swap_mem8($reg16){
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, 0);
		value = (char)((value >> 4) | (value << 4));
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}

macro InstructionExecute @srl_reg8($reg8)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((cpu.registers.$eval($reg8) & 0x01) != 0));
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) = (cpu.registers.$eval($reg8) >> 1);
		cpu.set_flag(ZERO_FLAG, (char)(cpu.registers.$eval($reg8) == 0));

	};
}

macro InstructionExecute @srl_mem8($reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 0);
		cpu.set_flag(CARRY_FLAG, (char)((value & 0x01) != 0));
		value = (value >> 1);
		cpu.set_flag(ZERO_FLAG, (char)(value == 0));
		cpu.advance_clocks(4);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}

macro InstructionExecute @bit_reg8($bit, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 1);
		cpu.set_flag(ZERO_FLAG, (char)((cpu.registers.$eval($reg8) & (1 << (char)$bit)) == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @bit_mem8($bit, $reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		ushort value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		cpu.set_flag(SUBTRACT_FLAG, 0);
		cpu.set_flag(HALF_CARRY_FLAG, 1);
		cpu.set_flag(ZERO_FLAG, (char)((value & (1 << (char)$bit)) == 0));
		cpu.advance_clocks(4);
	};
}

macro InstructionExecute @res_reg8($bit, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) &= (char)(~(1 << (char)$bit));
	};
}

macro InstructionExecute @res_mem8($bit, $reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		value &= (char)(~(1 << (char)$bit));
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}

macro InstructionExecute @set_reg8($bit, $reg8)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		cpu.registers.$eval($reg8) |= (1 << (char)$bit);
	};
}

macro InstructionExecute @set_mem8($bit, $reg16)
{
	return fn void(Cpu* cpu) {
		cpu.advance_clocks(4);
		char value = cpu.memory.memory_bus_read(cpu.registers.$eval($reg16), cpu);
		cpu.advance_clocks(4);
		value |= (1 << (char)$bit);
		cpu.memory.memory_bus_write(cpu.registers.$eval($reg16), value, cpu);
	};
}