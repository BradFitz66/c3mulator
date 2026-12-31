module emulator::memory_bank_controllers::no_mbc;
import emulator::memory_bank_controllers;
import emulator::gameboy;
import std::io;
struct NoMbc (MbcBase)
{
	int rom_size;
	GameBoy* gb;
}


fn void NoMbc.init(NoMbc* mbc) @dynamic{
	mbc.rom_size = 0;
}

fn MbcType NoMbc.get_type(NoMbc* mbc) @dynamic{
	return MbcType.NONE;
}

fn void NoMbc.reset(NoMbc* mbc) @dynamic{
}

fn void NoMbc.destroy(NoMbc* mbc) @dynamic{
	mbc.rom_size = 0;
	mem::free(mbc);

}
//Memory bus automatically defers to writing/reading to/from cartridge when there's no MBC
fn void NoMbc.write(NoMbc* mbc, ushort addr, char value) @dynamic{
}

fn char NoMbc.read(NoMbc* mbc, ushort addr) @dynamic{
	return 0;
}

fn char[] NoMbc.get_ram(NoMbc* mbc) @dynamic{
	return {};
}

fn bool? NoMbc.load_sram(NoMbc* mbc, Path sram_path) @dynamic{
	return true;
}