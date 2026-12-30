module emulator::cartridge;
import emulator::memory_bank_controllers::mbc;
import emulator::memory_bank_controllers::mbc1;
import emulator::memory_bank_controllers::mbc3;
import emulator::gameboy;
import emulator::cartridge_type;
import std::io;
const int MAX_CARTRIDGE_SIZE = 2 * 1024 * 1024;
faultdef INVALID_ROM_SIZE;
faultdef UNSUPPORTED_CARTRIDGE;

struct CartridgeLoadResult {
	char[] rom;
	bool supported;
}

struct CartridgeHeader {
	uint entry_point;
	char[48] nintendo_logo;
	char[15] title;
	char cgb_flag;
	char[2] new_licensee_code;
	char sgb_flag;
	char cartridge_type;
	char rom_size;
	char ram_size;
	char destination_code;
	char old_licensee_code;
	char mask_rom_version_number;
	char header_checksum;
	char[2] global_checksum_be;
} 

fn ushort CartridgeHeader.global_checksum(CartridgeHeader* self)
{
	return ((ushort)self.global_checksum_be[0] << 8) | self.global_checksum_be[1];
}

struct Cartridge{
	char[MAX_CARTRIDGE_SIZE] cartridge_data;
	CartridgeTypeInfo type_info;
	bool supported;
	MbcBase mbc;
	// char ram_bank;
	usz rom_size;
}

fn CartridgeHeader* Cartridge.header(Cartridge* self)
{
	return (CartridgeHeader*)&self.cartridge_data[0x100];
}
	
fn char[]? Cartridge.read_file(Cartridge* self, String filename, GameBoy* gb)
{
	File file = file::open(filename, "rb")!;
	defer (void)file.close();

	long size = file.size()!;
	if (size < 0x8000 || size > MAX_CARTRIDGE_SIZE) return INVALID_ROM_SIZE~;
	char[] rom = self.cartridge_data[:(usz)size];
	if (file.read(rom)! != size) return INVALID_ROM_SIZE~;
	char rom_size_code = self.header().rom_size;
	if (rom_size_code > 6 || size != ((long)0x8000 << rom_size_code)) return INVALID_ROM_SIZE~;
	self.type_info = cartridge_type::get_cartridge_type_info(self.header().cartridge_type);

	io::printf("Cartridge type: %s\n", self.type_info.type);
	io::printf("ROM size: %d bytes\n", size);
	io::printf("RAM size: %d bytes\n", self.type_info.has_ram ? 0x2000 : 0);
	io::printf("Destination code: %d\n", self.header().destination_code);
	io::printf("CGB flag: %d\n", self.header().cgb_flag);
	io::printf("SGB flag: %d\n", self.header().sgb_flag);
	io::printf("Old licensee code: %d\n", self.header().old_licensee_code);
	io::printf("Mask ROM version number: %d\n", self.header().mask_rom_version_number);
	io::printf("Header checksum: %d\n", self.header().header_checksum);
	io::printf("Global checksum: %d\n", self.header().global_checksum());

	if (self.type_info.type != NO_MBC && self.type_info.type != MBC1 && self.type_info.type != MBC3) io::eprintfn("Warning: Unsupported cartridge type.");
	if (self.type_info.type == NO_MBC && size != 0x8000) return INVALID_ROM_SIZE~;
	bool supported = false;

	foreach (supported_type : cartridge_type::SUPPORTED_TYPES)
	{
		if (supported_type == self.header().cartridge_type)
		{
			supported = true;
			break;
		}
	}

	self.mbc = null;
	switch(self.type_info.type){
		case MBC1:
			Mbc1* mbc = mem::new(Mbc1);
			mbc.gb = gb;
			self.mbc = mbc;
			Mbc1.init(mbc);
			break;
		case MBC3:
			Mbc3* mbc = mem::new(Mbc3);
			mbc.gb = gb;
			self.mbc = mbc;
			Mbc3.init(mbc);
			break;
		default:
			io::eprintfn("No MBC implementation for cartridge type: %s", self.type_info.type);
			break;
	}


	if (rom.len < self.cartridge_data.len) self.cartridge_data[rom.len..] = 0;
	self.rom_size = rom.len;
	self.supported = supported;
	return rom;
}
