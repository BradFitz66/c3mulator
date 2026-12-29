
<*
* Contains the implementation of the MBC1 memory bank controller for the emulator.
* ToDo: Ensure it actually works?
*>
module emulator::memory_bank_controllers::mbc1;
import emulator::memory;
import emulator::cpu;
fn char read(Memory* mem, ushort address, Cpu* cpu) {
	usz bank = 0;
	if (address >= 0x4000) {
		bank = ((usz)mem.rom_bank_upper << 5) | (usz)(mem.rom_bank ? mem.rom_bank : 1);
	}
	else if (mem.rom_banking_mode) {
		bank = (usz)mem.rom_bank_upper << 5;
	}
	bank %= cpu.cartridge.rom_size / 0x4000;
	return cpu.cartridge.cartridge_data[bank * 0x4000 + (usz)(address & 0x3FFF)];
}

fn void write(Memory* mem, ushort address, char value, Cpu* cpu) {
	if (address >= 0x2000 && address < 0x4000) {
		mem.rom_bank = value & 0x1F;
	}
	else if (address >= 0x4000 && address < 0x6000) {
		mem.rom_bank_upper = value & 0x03;
	}
	else if (address >= 0x6000) {
		mem.rom_banking_mode = value & 0x01;
	}
}