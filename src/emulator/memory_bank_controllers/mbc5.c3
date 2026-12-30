
<*
* Contains the implementation of the MBC5 memory bank controller for the emulator.
* ToDo: Ensure it actually works?
*>
module emulator::memory_bank_controllers::mbc5;
import emulator::cartridge;
import emulator::memory;
import emulator::memory_bank_controllers::mbc;
import emulator::cpu;
import emulator::gameboy;
import std::io;

//MBC5 can have a max of 8MiB of RAM
const uint MAX_MBC5_RAM_SIZE = 8 * 1024 * 1024;

struct Mbc5 (MbcBase){
	char[] ram;
	usz rom_bank;
	usz ram_bank;
	bool ram_enabled;
	GameBoy* gb;
}

fn void Mbc5.init(Mbc5* mbc) @dynamic {
	mbc.rom_bank = 1;
	mbc.ram_enabled = false;
	mbc.ram = mem::new_array(char, MAX_MBC5_RAM_SIZE);
}

fn void Mbc5.reset(Mbc5* mbc) @dynamic {
	mbc.rom_bank = 1;
	mbc.ram_bank = 0;
	mbc.ram_enabled = false;
	mem::free(mbc.ram.ptr);
	mbc.ram = mem::new_array(char, MAX_MBC5_RAM_SIZE);
}

fn void Mbc5.destroy(Mbc5* mbc) @dynamic {
	mem::free(mbc.ram.ptr);
	mem::free(mbc);
}

fn char Mbc5.read(Mbc5* mbc, ushort address) @dynamic {
	usz bank = 0;

	switch(address){
		case 0x0000 .. 0x3FFF:
			return mbc.gb.cpu.cartridge.cartridge_data[address];
		case 0x4000 .. 0x7FFF:
			bank = mbc.rom_bank % (mbc.gb.cpu.cartridge.rom_size / 0x4000);
			usz bank_address = (usz)address - 0x4000;
			usz bank_offset = 0x4000 * bank;
			return mbc.gb.cpu.cartridge.cartridge_data[bank_offset + bank_address];
		case 0xA000 .. 0xBFFF:
			if(mbc.ram_enabled) {
				usz ram_offset = 0x2000 * (usz)mbc.ram_bank;
				usz ram_address = ((usz)address - 0xA000) + ram_offset;
				return mbc.ram[ram_address];
			}
			break;
	}

	return mbc.gb.cpu.cartridge.cartridge_data[address];
}

fn void Mbc5.write(Mbc5* mbc, ushort address, char value) @dynamic {
	switch(address) {
		case 0x0000 .. 0x1FFF:
			mbc.ram_enabled = (value & 0x0F) == 0x0A;
			if(!mbc.ram_enabled) {
				mbc.gb.save_sram()!!;
			}
			break;
		case 0x2000 .. 0x2FFF:
			mbc.rom_bank = (mbc.rom_bank & 0x100) | (usz)value;
			break;
		case 0x3000 .. 0x3FFF:
			mbc.rom_bank = ((usz)value & 0x01) << 8 | (mbc.rom_bank & 0xFF);
			break;
		case 0x4000 .. 0x5FFF:
			mbc.ram_bank = (usz)value & 0x0F;
			break;
		case 0xA000 .. 0xBFFF:
			if(mbc.ram_enabled) {
				usz ram_offset = 0x2000 * (usz)mbc.ram_bank;
				usz ram_address = ((usz)address - 0xA000) + ram_offset;
				mbc.ram[ram_address] = value;
			}
			break;
	}
}

fn MbcType Mbc5.get_type(Mbc5* mbc) @dynamic {
	return MbcType.MBC5;
}

fn char[] Mbc5.get_ram(Mbc5* mbc) @dynamic {
	return mbc.ram;
}

fn bool? Mbc5.load_sram(Mbc5* mbc, Path sram_path) @dynamic {
	if (io::path::exists(sram_path)) {
		File sram_file = file::open(sram_path, "rb")!;
		defer (void)sram_file.close();
		char[] sram_data = mbc.get_ram();
		if (sram_file.size()! != (long)sram_data.len) {
			return cartridge::INVALID_SRAM_SIZE~;
		}
		if (sram_file.read(sram_data)! != sram_data.len) {
			return cartridge::INVALID_SRAM_SIZE~;
		}
	}
	return true;
}