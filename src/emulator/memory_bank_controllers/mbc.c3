module emulator::memory_bank_controllers::mbc;

interface MbcBase{
	fn void init();
	fn void reset();
	fn void write(ushort addr, char value);
	fn char read(ushort addr);
}
	
