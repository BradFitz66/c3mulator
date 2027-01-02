module emulator::gameboy;
import emulator::ppu;
import emulator::cpu;
import emulator::cartridge;
import emulator::cartridge_type;
import emulator::joypad;
import emulator::app;
import emulator::memory;
import emulator::timer;
import std::io;

faultdef INVALID_ROM_TITLE;

struct GameBoyState{
	uint version;
	char[] watermark;
	Memory memory;
	CpuState cpu;
	PpuState ppu;
	TimerState timer;
	bool halted;
}

struct GameBoy{
	Cpu* cpu;
	Ppu* ppu;
	Joypad* joypad;
	Cartridge* cartridge;
	GameBoyState state;
	bool halted;
	bool rom_loaded;
}


fn GameBoy* GameBoy.init(GameBoy* gb)
{
	*gb = {
		.cpu = mem::new(Cpu).init(),
		.ppu = mem::new(Ppu).init(),
		.joypad = mem::new(Joypad).init(),
		.cartridge = null,
		.halted = false,
		.rom_loaded = false
	};
	gb.cpu.ppu = gb.ppu;
	gb.cpu.joypad = gb.joypad;
	gb.ppu.cpu = gb.cpu;
	gb.ppu.reset();
	return gb;
}

fn void GameBoy.destroy(GameBoy* gb)
{
	if (gb.cartridge) gb.cartridge.destroy();
	if (gb.cpu) {
		gb.cpu.serial_out.free();
		gb.cpu.breakpoints.free();
		mem::free(gb.cpu.memory);
		mem::free(gb.cpu.timer);
		mem::free(gb.cpu.apu);
		mem::free(gb.cpu);
	}
	mem::free(gb.ppu);
	mem::free(gb.joypad);
	mem::free(gb);
}

fn void GameBoy.run(GameBoy* gb)
{
	if(gb.cpu.hit_breakpoint){
		return;
	}
	gb.cpu.tick(gb);


}

fn void GameBoy.load_from_state(GameBoy* gb){
	GameBoyState* state = &gb.state;
	state.watermark = emulator::APP_WATERMARK;
	// Preserve the CPU-owned allocations and the debugger's memory view.
	*gb.cpu.memory = state.memory;
	gb.cpu.state = state.cpu;
	gb.cpu.hit_breakpoint = false;
	gb.cpu.breakpoint_bypass_pending = false;
	gb.cpu.timer.state = state.timer;
	gb.halted = state.halted;
	gb.rom_loaded = true;
	gb.ppu.state = state.ppu;
}

fn void GameBoy.update_state(GameBoy* gb)
{
	GameBoyState* state = &gb.state;
	state.memory = *gb.cpu.memory;
	state.version = emulator::APP_VERSION;
	state.watermark = emulator::APP_WATERMARK;
	state.cpu = gb.cpu.state;
	state.ppu = gb.ppu.state;
	state.timer = gb.cpu.timer.state;
	state.halted = gb.halted;
}


fn bool? GameBoy.save_sram(GameBoy* gb) => @pool()
{
	if (!gb.cartridge) {
		return false;
	}
	Path p = app::app_path;

	String rom_title = (String)&gb.cartridge.header().title;
	sz title_len = rom_title.index_of_char(0) ?? rom_title.len;
	ushort global_checksum = gb.cartridge.header().global_checksum();
	rom_title = rom_title[:title_len];
	if (!rom_title || rom_title == "." || rom_title == "..") return INVALID_ROM_TITLE~;
	foreach (c : rom_title) {
		if (io::path::is_reserved_path_char(c)) return INVALID_ROM_TITLE~;
	}
	//Append checksum to the filename to avoid collisions
	rom_title = string::tformat("%s-%04X", rom_title, global_checksum);
	Path sram_path = p.append(tmem, rom_title, extension: "sav")!;

	File f = file::open(sram_path, "wb")!;
	defer (void)f.close();

	char[] cartridge_ram = gb.cartridge.mbc.get_ram();

	if (cartridge_ram.len > 0) {
		if (f.write(cartridge_ram)! != cartridge_ram.len) return io::INCOMPLETE_WRITE~;
	}
	f.close()!;
	return true;

}

fn bool? GameBoy.load_cartridge(GameBoy* gb, String filename)
{
	Cartridge* cartridge = mem::new(Cartridge);
	if (catch err = cartridge.read_file(filename,gb))
	{
		free(cartridge);
		io::printfn("Could not load cartridge: %s", err);
		return err~;
	}
	if (gb.cartridge) {
		if (gb.cartridge.mbc) gb.cartridge.mbc.destroy();
		*gb.cartridge = *cartridge;
		free(cartridge);
	}
	else {
		gb.cartridge = cartridge;
	}
	gb.cpu.cartridge = gb.cartridge;
	gb.cpu.memory.load_rom_data(&gb.cartridge.cartridge_data);
	gb.cpu.reset();
	gb.ppu.reset();
	gb.cpu.apu.reset(gb.cpu.memory);
	gb.rom_loaded = true;
	
	return true;
}