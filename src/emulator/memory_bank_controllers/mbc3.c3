
<*
* Contains the implementation of the MBC3 memory bank controller for the emulator.
* ToDo: Ensure it actually works?
*>
module emulator::memory_bank_controllers::mbc3;
import emulator::memory;
import emulator::memory_bank_controllers::mbc;
import emulator::cpu;
import emulator::gameboy;

struct Mbc3 (MbcBase){
	char[0x8000] ram;
	usz rom_bank;
	usz ram_bank;
	bool ram_enabled;
	GameBoy* gb;
}

fn void Mbc3.init(Mbc3* mbc) @dynamic {
	mbc.rom_bank = 1;
	mbc.ram_enabled = false;
	mbc.ram = {};
}

fn void Mbc3.reset(Mbc3* mbc) @dynamic {
	mbc.rom_bank = 1;
	mbc.ram_bank = 0;
	mbc.ram_enabled = false;
	mbc.ram = {};
}

fn char Mbc3.read(Mbc3* mbc, ushort address) @dynamic {
	usz bank = 0;

	switch(address){
		case 0x0000 .. 0x3FFF:
			return mbc.gb.cpu.cartridge.cartridge_data[address];
		case 0x4000 .. 0x7FFF:
			ushort bank_address = address - 0x4000;
			uint bank_offset = 0x4000 * (uint)mbc.rom_bank;
			return mbc.gb.cpu.cartridge.cartridge_data[bank_offset + bank_address];
		case 0xA000 .. 0xBFFF:
			ushort ram_offset = 0x2000 * (ushort)mbc.ram_bank;
			ushort ram_address = (address - 0xA000) + ram_offset;
			return mbc.ram[ram_address];
	}

	return mbc.gb.cpu.cartridge.cartridge_data[address];
}

fn void Mbc3.write(Mbc3* mbc, ushort address, char value) @dynamic {
	switch(address) {
		case 0x0000 .. 0x1FFF:
			if(value == 0x0A){
				mbc.ram_enabled = true;
			} else if(value == 0x00) {
				mbc.ram_enabled = false;
			}
			break;
		case 0x2000 .. 0x3FFF:
			mbc.rom_bank = (usz)value & 0x7F;
			if(mbc.rom_bank == 0) {
				mbc.rom_bank = 1;
			}
			break;
		case 0x4000 .. 0x5FFF:
			mbc.ram_bank = (usz)value & 0x03;
			break;
		case 0xA000 .. 0xBFFF:
			if(mbc.ram_enabled) {
				ushort ram_offset = 0x2000 * (ushort)mbc.ram_bank;
				ushort ram_address = (address - 0xA000) + ram_offset;
				mbc.ram[ram_address] = value;
			}
			break;
	}
}