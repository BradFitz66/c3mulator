
<*
* Contains the implementation of the MBC3 memory bank controller for the emulator.
* ToDo: Ensure it actually works?
*>
module emulator::memory_bank_controllers::mbc3;
import emulator::cartridge;
import emulator::memory;
import emulator::memory_bank_controllers::mbc;
import emulator::cpu;
import emulator::gameboy;
import std::io;

//MBC3 can have a max of 32KB of RAM
const uint MAX_MBC3_RAM_SIZE = 32 * 1024;

struct Mbc3 (MbcBase){
	char[] ram;
	usz rom_bank;
	usz ram_bank;
	bool ram_enabled;
	GameBoy* gb;
}

fn void Mbc3.init(Mbc3* mbc) @dynamic {
	mbc.rom_bank = 1;
	mbc.ram_enabled = false;
	mbc.ram = mem::new_array(char, MAX_MBC3_RAM_SIZE);
}

fn void Mbc3.reset(Mbc3* mbc) @dynamic {
	mbc.rom_bank = 1;
	mbc.ram_bank = 0;
	mbc.ram_enabled = false;
	mem::free(mbc.ram.ptr);
	mbc.ram = mem::new_array(char, MAX_MBC3_RAM_SIZE);
}

fn void Mbc3.destroy(Mbc3* mbc) @dynamic {
	mem::free(mbc.ram.ptr);
	mem::free(mbc);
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

fn bool? Mbc3.load_sram(Mbc3* mbc, Path sram_path) @dynamic {
	if (io::path::exists(sram_path)) {
		//Open sram file and load it into MBC RAM
		File sram_file = file::open(sram_path, "rb")!;
		defer (void)sram_file.close();
		char[] sram_data = mbc.get_ram();
		if (sram_file.size()! != (long)sram_data.len) {
			io::eprintfn("Invalid SRAM size in file. Expected %d bytes, got %d bytes.", sram_data.len, sram_file.size()!);
			return cartridge::INVALID_SRAM_SIZE~;
		}
		if (sram_file.read(sram_data)! != sram_data.len) {
			io::eprintfn("Could not read full SRAM data from file: %s", sram_path);
			return cartridge::INVALID_SRAM_SIZE~;
		}

		io::printf("Successfully loaded SRAM data from file: %s\n", sram_path);
		
	}
	else{
		io::printf("No SRAM file found for cartridge: %s\n", sram_path);
	}
	return true;
}

fn void Mbc3.write(Mbc3* mbc, ushort address, char value) @dynamic {
	switch(address) {
		case 0x0000 .. 0x1FFF:

			//Most games seem to enable/disable ram when saving, so I hardcoded the save routine for this case.
			if(value == 0x0A){
				mbc.ram_enabled = true;
			} else if(value == 0x00) {
				mbc.ram_enabled = false;
				mbc.gb.save_sram()!!;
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

fn char[] Mbc3.get_ram(Mbc3* mbc) @dynamic {
	return mbc.ram;
}

fn MbcType Mbc3.get_type(Mbc3* mbc) @dynamic {
	return MbcType.MBC3;
}