module emulator::memory_bank_controllers::mbc;
import std::io::path;

enum MbcType : int {
	NONE,
	MBC1,
	MBC2,
	MBC3,
	MBC5
}

interface MbcBase{
	fn void init();
	fn void reset();
	fn void destroy();
	fn void write(ushort addr, char value);
	fn char read(ushort addr);
	fn char[] get_ram();
	fn MbcType get_type();
	fn bool? load_sram(Path sram_path);
}
	
