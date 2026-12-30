
<*
* Contains the implementation of the MBC1 memory bank controller for the emulator.
* ToDo: Ensure it actually works?
*>
module emulator::memory_bank_controllers::mbc1;
import std::io;
import emulator::memory_bank_controllers::mbc;
import emulator::memory;
import emulator::cartridge;
import emulator::gameboy;
import emulator::cpu;

const uint MAX_MBC1_RAM_SIZE = 32 * 1024;
struct Mbc1 (MbcBase) {
	char[] ram;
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
	self.ram = mem::new_array(char, MAX_MBC1_RAM_SIZE);
}

fn void Mbc1.reset(Mbc1* self) @dynamic{
	self.ram_enabled = 0;
	self.rom_bank = 1;
	self.rom_bank_upper = 0;
	self.rom_banking_mode = 0;
	mem::free(self.ram.ptr);
	self.ram = mem::new_array(char, MAX_MBC1_RAM_SIZE);
}

fn void Mbc1.destroy(Mbc1* self) @dynamic {
	mem::free(self.ram.ptr);
	mem::free(self);
}


fn char Mbc1.read(Mbc1* self, ushort addr) @dynamic {
	switch(addr) {
		case 0x0000 .. 0x3FFF:
			return self.gb.cpu.cartridge.cartridge_data[addr];
		case 0x4000 .. 0x7FFF:
			usz bank = ((usz)self.rom_bank_upper << 5) | (self.rom_bank ? self.rom_bank : 1);
			bank %= self.gb.cpu.cartridge.rom_size / 0x4000;
			ushort bank_address = addr - 0x4000;
			return self.gb.cpu.cartridge.cartridge_data[bank * 0x4000 + bank_address];
		case 0xA000 .. 0xBFFF:
			if(self.ram_enabled) {
				ushort offset = 0x2000 * (ushort)self.rom_bank;
				ushort ram_address = (addr - 0xA000) + offset;
				return self.ram[ram_address];
			}
			break;
	}
	return self.gb.cpu.cartridge.cartridge_data[addr];
}

fn void Mbc1.write(Mbc1* self, ushort addr, char value) @dynamic{
	switch(addr) {
		case 0x0000 .. 0x1FFF:
			self.ram_enabled = (char)((value & 0x0F) == 0x0A);
			if(!self.ram_enabled) {
				self.gb.save_sram()!!;
			}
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
			if(self.ram_enabled) {
				ushort offset = 0x2000 * (ushort)self.rom_bank;
				ushort ram_address = (addr - 0xA000) + offset;
				self.ram[ram_address] = value;
			}
			break;
	}
}

fn char[] Mbc1.get_ram(Mbc1* self) @dynamic {
	return self.ram;
}

fn bool? Mbc1.load_sram(Mbc1* self, Path sram_path) @dynamic {
	if (io::path::exists(sram_path)) {
		File sram_file = file::open(sram_path, "rb")!;
		defer (void)sram_file.close();
		char[] sram_data = self.get_ram();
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

fn MbcType Mbc1.get_type(Mbc1* self) @dynamic {
	return MbcType.MBC1;
}