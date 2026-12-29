module emulator::interrupts;
import emulator::cpu;
import emulator::memory;

constset InterruptFlags : char
{
	VBLANK   = 1<<0,
	LCD_STAT = 1<<1,
	TIMER    = 1<<2,
	SERIAL   = 1<<3,
	JOYPAD   = 1<<4
}



constset InterruptHandlers : ushort {
	VBLANK_HANDLER   = 0x0040,
	LCD_STAT_HANDLER = 0x0048,
	TIMER_HANDLER    = 0x0050,
	SERIAL_HANDLER   = 0x0058,
	JOYPAD_HANDLER   = 0x0060
}

fn void interrupt_enable_write(Cpu* cpu, char value)
{
	cpu.memory.ie = value;
}

fn void interrupt_flag_write(Cpu* cpu, char value)
{
	cpu.memory.data[0xFF0F] = value;
}

fn void interrupt_raise_flag(Cpu* cpu, InterruptFlags flag)
{
	cpu.memory.data[0xFF0F] |= (char)flag;
}

fn void interrupt_jump_to(Cpu* cpu, InterruptHandlers handler)
{
	cpu.advance_clocks(4);
	cpu.registers.sp--;
	cpu.advance_clocks(4);
	cpu.memory.memory_bus_write(cpu.registers.sp, cpu.registers.pchi, cpu);
	cpu.registers.sp--;
	cpu.advance_clocks(4);
	cpu.memory.memory_bus_write(cpu.registers.sp, cpu.registers.pclo, cpu);
	cpu.advance_clocks(4);
	cpu.registers.pc = (ushort)handler;
	cpu.advance_clocks(4);
	cpu.master_interrupts_enabled = false;
}

fn void interrupt_service_routine(Cpu* cpu)
{
	char interrupt_enable = cpu.memory.ie;
	char interrupt_flag = cpu.memory.data[0xFF0F];
	bool pending = ((interrupt_enable & interrupt_flag) & 0x1F) != 0;

	if (pending)
	{
		if(cpu.halt_count == CPU_HALTED){
			cpu.advance_clocks(4);
			cpu.halt_count = CPU_NORMAL;
		}
		if(!cpu.master_interrupts_enabled)
		{
			return;
		}
		bool enable_vblank   = (bool)memory::check_bit(interrupt_enable, 0);
		bool enable_lcd_stat = (bool)memory::check_bit(interrupt_enable, 1);
		bool enable_timer    = (bool)memory::check_bit(interrupt_enable, 2);
		bool enable_serial   = (bool)memory::check_bit(interrupt_enable, 3);
		bool enable_joypad   = (bool)memory::check_bit(interrupt_enable, 4);
		bool flag_vblank     = (bool)memory::check_bit(interrupt_flag  , 0);
		bool flag_lcd_stat   = (bool)memory::check_bit(interrupt_flag  , 1);
		bool flag_timer      = (bool)memory::check_bit(interrupt_flag  , 2);
		bool flag_serial     = (bool)memory::check_bit(interrupt_flag  , 3);
		bool flag_joypad     = (bool)memory::check_bit(interrupt_flag  , 4);
		
		if(enable_vblank && flag_vblank){
			memory::@clear_bit(cpu.memory.data[0xFF0F], 0);
			interrupt_jump_to(cpu, VBLANK_HANDLER);
		}
		else if(enable_lcd_stat && flag_lcd_stat){
			memory::@clear_bit(cpu.memory.data[0xFF0F], 1);
			interrupt_jump_to(cpu, LCD_STAT_HANDLER);
		}
		else if(enable_timer && flag_timer){
			memory::@clear_bit(cpu.memory.data[0xFF0F], 2);
			interrupt_jump_to(cpu, TIMER_HANDLER);
		}
		else if(enable_serial && flag_serial){
			memory::@clear_bit(cpu.memory.data[0xFF0F], 3);
			interrupt_jump_to(cpu, SERIAL_HANDLER);
		}
		else if(enable_joypad && flag_joypad){
			memory::@clear_bit(cpu.memory.data[0xFF0F], 4);
			interrupt_jump_to(cpu, JOYPAD_HANDLER);
		}

	}
}