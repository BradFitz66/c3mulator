module emulator::memory;
import emulator;
import std::io;
import std::core::dstring;

constset MemoryArea : String
{
	ROM0 = "ROM0",
	ROMX = "ROMX",
	VRAM = "VRAM",
	EXTERNAL_RAM = "External RAM",
	WORK_RAM = "Work RAM",
	ECHO_RAM = "Echo RAM",
	OAM = "OAM",
	UNUSED = "Unused",
	IO = "IO",
	HIGH_RAM = "High RAM",
	INTERRUPT_ENABLE = "Interrupt Enable"
}

macro check_bit(value, bit) => ((value >> bit) & 1);
macro @clear_bit(#value, bit) => (#value &= ~(1 << bit));
macro bit(n) => (1<<(n));
macro @change_bit(#value, new_bit_value, bit) => #value ^= ($Typeof(#value))((-new_bit_value ^ #value) & (1 << (int)bit));

struct Memory
{
	union {
		char[64*1024] data;
		struct{
            char[0x4000] rom0;      // 0000-3FFF 
            char[0x4000] romx;      // 4000-7FFF
            char[0x2000] vram;      // 8000-9FFF
            char[0x2000] eram;      // A000-BFFF
            char[0x1000] wram0;     // C000-CFFF
            char[0x1000] wramx;     // D000-DFFF
            char[0x1E00] echo;      // E000-FDFF
            char[0x00A0] oam;       // FE00-FE9F
            char[0x0060] unusable;  // FEA0-FEFF
            char[0x0080] io_regs;   // FF00-FF7F
            char[0x007F] hram;      // FF80-FFFE
            char ie;                // FFFF
		}
	}
}



fn Memory* Memory.init(Memory* mem)
{
	for (int i = 0; i < 64*1024; i++) {
		mem.data[i] = 0;
	}
	return mem;
}

fn void Memory.load_rom_data(Memory* mem, char[] rom_data)
{
	mem.data[:mem.rom0.len] = rom_data[:mem.rom0.len];
}

fn char Memory.memory_bus_read(Memory* mem, ushort address, Cpu* cpu, bool cpu_access = true, Joypad* joypad = null){
	switch(address){
		case 0x0000..0x7FFF:
			if(cpu.cartridge.mbc!=null && cpu.cartridge.mbc.get_type() != MbcType.NONE){
				return cpu.cartridge.mbc.read(address);
			}
			else if(cpu.cartridge.mbc != null && cpu.cartridge.mbc.get_type() == MbcType.NONE || cpu.cartridge.mbc == null){
				return cpu.cartridge.cartridge_data[address];
			}
		case 0xA000..0xBFFF:
			if(cpu.cartridge.mbc != null && cpu.cartridge.mbc.get_type() != MbcType.NONE){
				return cpu.cartridge.mbc.read(address);
			}else if(cpu.cartridge.mbc != null && cpu.cartridge.mbc.get_type() == MbcType.NONE){
				return cpu.cartridge.cartridge_data[address];
			}
			break;
		case 0x8000..0x9FFF:
			if(cpu_access && ppu::lcdc_enable_lcd(cpu.ppu) && ppu::lcds_mode(cpu.ppu) == ppu::LCDS_MODE_3_DRAWING){
				return 0xFF;
			}
			break;

		case 0xFE00..0xFE9F:
			if(cpu_access && ppu::lcdc_enable_lcd(cpu.ppu) &&
				(ppu::lcds_mode(cpu.ppu) == ppu::LCDS_MODE_2_OAM_SEARCH || ppu::lcds_mode(cpu.ppu) == ppu::LCDS_MODE_3_DRAWING)) {
				return 0xFF;
			}
			break;
		case 0xFEA0..0xFEFF:
			if( ppu::lcds_mode(cpu.ppu) == ppu::LCDS_MODE_3_DRAWING) {
				return 0xFF;
			}
			return 0;
		case 0xE000..0xFDFF:
			return mem.data[address - 0x2000];
		case 0xFF00:
			return (joypad ? joypad : cpu.joypad).read(cpu);
		case 0xFF10..0xFF3F:
			return cpu.apu.read(address, mem);
		case 0xFF03:
			return 0xFF;
		case 0xFF04:
			return cpu.timer.state.div;
		case 0xFF05:
			return cpu.timer.state.tima;
		case 0xFF06:
			return cpu.timer.state.tma;
		case 0xFF07:
			return (char)(cpu.timer.state.tac | 0xF8);
		case 0xFF08:
			return 0xFF;
		case 0xFF09:
			return 0xFF;
		case 0xFF0F:
			return (char)(mem.data[address] | 0xE0);
		case 0xFF40:
			return cpu.ppu.lcd_registers.control;
		case 0xFF41:
			return (char)(cpu.ppu.lcd_registers.status | 0x80);
		case 0xFF42:
			return cpu.ppu.lcd_registers.scroll_y;
		case 0xFF43:
			return cpu.ppu.lcd_registers.scroll_x;
		case 0xFF44:
			return cpu.ppu.lcd_registers.line;
		case 0xFF45:
			return cpu.ppu.lcd_registers.line_compare;
		case 0xFF46:
			return cpu.ppu.lcd_registers.oam_dma;
		case 0xFF47:
			return cpu.ppu.lcd_registers.bg_palette;
		case 0xFF48:
			return cpu.ppu.lcd_registers.obj_palette_0;
		case 0xFF49:
			return cpu.ppu.lcd_registers.obj_palette_1;
		case 0xFF4A:
			return cpu.ppu.lcd_registers.window_y;
		case 0xFF4B:
			return cpu.ppu.lcd_registers.window_x;
		case 0xFF4D:
			return 0xFF;
	}
	return mem.data[address];
}

macro void Memory.memory_bus_write(Memory* mem, ushort address, value, Cpu* cpu, Joypad* joypad = null){
	$switch $Typeof(value):
		$case char:
			mem.memory_bus_write_byte(address, value, cpu, joypad);
		$case ushort:
			mem.memory_bus_write_word(address, value, cpu);
	$endswitch
}

fn void Memory.memory_bus_write_word(Memory* mem, ushort address, ushort value, Cpu* cpu){
	mem.memory_bus_write_byte(address, (char)(value & 0xFF), cpu);
	mem.memory_bus_write_byte((ushort)(address + 1), (char)((value >> 8) & 0xFF), cpu);
}

fn void Memory.memory_bus_write_byte(Memory* mem, ushort address, char value, Cpu* cpu, Joypad* joypad = null){
	switch(address){
		case 0x0000..0x7FFF:
			if(cpu.cartridge.mbc != null && cpu.cartridge.mbc.get_type() != MbcType.NONE){
				cpu.cartridge.mbc.write(address, value);
			}
			// Without a bank controller, ROM is read-only.
			return;
		case 0xA000..0xBFFF:
			if(cpu.cartridge.mbc != null && cpu.cartridge.mbc.get_type() != MbcType.NONE){
				cpu.cartridge.mbc.write(address, value);
			}else if(cpu.cartridge.mbc != null && cpu.cartridge.mbc.get_type() == MbcType.NONE || cpu.cartridge.mbc == null){
				cpu.cartridge.cartridge_data[address] = value;
			}
			return;
		case 0x8000..0x9FFF:
			if(ppu::lcdc_enable_lcd(cpu.ppu) && ppu::lcds_mode(cpu.ppu) == ppu::LCDS_MODE_3_DRAWING) return;
			break;
		case 0xE000..0xFDFF:
			mem.data[address - 0x2000] = value;
			return;
		case 0xFE00..0xFE9F:
			if(ppu::lcdc_enable_lcd(cpu.ppu) &&
				(ppu::lcds_mode(cpu.ppu) == ppu::LCDS_MODE_2_OAM_SEARCH || ppu::lcds_mode(cpu.ppu) == ppu::LCDS_MODE_3_DRAWING)) return;
			break;
		case 0xFEA0..0xFEFF:
		case 0xFF44:
		case 0xFF4D:
			return;
		case 0xFF00:
			(joypad ? joypad : cpu.joypad).write(value, cpu);
			return;
		case 0xFF02:
			if(value == 0x81) cpu.serial_out.append_char(mem.data[0xFF01]);
			break;

		case 0xFF04:
			cpu.timer.write_div(value);
			return;
		case 0xFF05:
			cpu.timer.write_tima(value);
			return;
		case 0xFF06:
			cpu.timer.write_tma(value);
			return;
		case 0xFF07:
			cpu.timer.write_tac(value);
			return;
		case 0xFF10..0xFF3F:
			return cpu.apu.write(address, value, mem);
		case 0xFF0F:
			interrupts::interrupt_flag_write(cpu, value);
			return;
		case 0xFF40:
			cpu.ppu.on_lcd_control_write(value);
			return;
		case 0xFF41:
			cpu.ppu.on_lcd_status_write(value);
			return;
		case 0xFF42:
			cpu.ppu.lcd_registers.scroll_y = value;
			return;
		case 0xFF43:
			cpu.ppu.lcd_registers.scroll_x = value;
			return;
		case 0xFF45:
			cpu.ppu.on_line_compare_write(value);
			return;
		case 0xFF46:
			cpu.ppu.lcd_registers.oam_dma = value;
			ushort src_addr = (ushort)value * 0x100;
			for (ushort i = 0; i < 160; i++) {
				mem.data[0xFE00 + i] = mem.memory_bus_read((ushort)(src_addr + i), cpu, false);
			}
			return;
		case 0xFF47:
			cpu.ppu.lcd_registers.bg_palette = value;
			cpu.ppu.on_palette_write(address);
			return;
		case 0xFF48:
			cpu.ppu.lcd_registers.obj_palette_0 = value;
			cpu.ppu.on_palette_write(address);
			return;
		case 0xFF49:
			cpu.ppu.lcd_registers.obj_palette_1 = value;
			cpu.ppu.on_palette_write(address);
			return;
		case 0xFF4A:
			cpu.ppu.lcd_registers.window_y = value;
			return;
		case 0xFF4B:
			cpu.ppu.lcd_registers.window_x = value;
			return;
		case 0xFFFF:
			interrupts::interrupt_enable_write(cpu, value);
			return;
	}
	mem.data[address] = value;
}
