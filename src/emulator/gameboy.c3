module emulator::gameboy;
import emulator::ppu;
import emulator::cpu;
import emulator::cartridge;
import emulator::cartridge_type;
import emulator::joypad;
import emulator::memory;
import emulator::timer;
import std::io;

struct GameBoyState{
	uint version;
	char[] watermark;
	Memory memory;
	CpuState cpu;
	PpuState ppu;
	Timer timer;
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
	gb.cpu.memory = &state.memory;
	gb.cpu.state = state.cpu;
	gb.cpu.hit_breakpoint = false;
	gb.cpu.breakpoint_bypass_pending = false;
	gb.cpu.timer = &state.timer;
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
	state.timer = *gb.cpu.timer;
	state.halted = gb.halted;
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
	gb.rom_loaded = true;
	
	return true;
}