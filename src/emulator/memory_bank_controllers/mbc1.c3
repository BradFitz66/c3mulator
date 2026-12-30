
<*
* Contains the implementation of the MBC1 memory bank controller for the emulator.
* ToDo: Ensure it actually works?
*>
module emulator::memory_bank_controllers::mbc1;
import emulator::memory_bank_controllers::mbc;
import emulator::memory;
import emulator::cartridge;
import emulator::gameboy;
import emulator::cpu;
struct Mbc1 (MbcBase) {
	char ram_enabled;
	usz rom_bank;
	char rom_bank_upper;
	char rom_banking_mode;
	GameBoy* gb;
}

fn void Mbc1.init(Mbc1* self) @dynamic {
	self.ram_enabled = 0;
	self.rom_bank = 1;
	self.rom_bank_upper = 0;
	self.rom_banking_mode = 0;
}

fn char Mbc1.read(Mbc1* self, ushort addr) @dynamic {
	usz bank = 0;
	if (addr >= 0x4000) {
		bank = ((usz)self.rom_bank_upper << 5) | (self.rom_bank ? self.rom_bank : 1);
	}
	else if (self.rom_banking_mode) {
		bank = (usz)self.rom_bank_upper << 5;
	}
	bank %= self.gb.cpu.cartridge.rom_size / 0x4000;
	return self.gb.cpu.cartridge.cartridge_data[bank * 0x4000 + (usz)(addr & 0x3FFF)];
}

fn void Mbc1.write(Mbc1* self, ushort addr, char value) @dynamic{
	switch(addr) {
		case 0x0000 .. 0x1FFF:
			self.ram_enabled = (char)((value & 0x0F) == 0x0A);
			break;
		case 0x2000 .. 0x3FFF:
			self.rom_bank = (usz)(value & 0x1F);
			break;
		case 0x4000 .. 0x5FFF:
			self.rom_bank_upper = value & 0x03;
			break;
		case 0x6000 .. 0x7FFF:
			self.rom_banking_mode = value & 0x01;
			break;
		case 0xA000 .. 0xBFFF:
			ushort offset = 0x2000 * (ushort)self.rom_bank;
			ushort ram_address = (addr - 0xA000) + offset;
			self.gb.cpu.memory.memory_bus_write(ram_address, value, self.gb.cpu);
			break;
	}
}

fn void Mbc1.reset(Mbc1* self) @dynamic{
	self.ram_enabled = 0;
	self.rom_bank = 1;
	self.rom_bank_upper = 0;
	self.rom_banking_mode = 0;
}

