module emulator::app;
import emulator::timer;
import emulator::memory;
import emulator::cpu;
import emulator::gameboy;
import emulator::app::gfx;
import emulator::ppu;
import emulator::imgui::debugger;
import emulator::imgui::menubar;
import sdl3;
import imgui;


import std::io;
import std::core::dstring;
import std::time;
import std::time::clock;


const double CPU_CYCLES_PER_NANOSECOND = 4_194_304.0 / 1_000_000_000.0;
const ulong MAX_CYCLES_PER_UPDATE = 419_431;

enum AppStatus{
	APP_OK,
	APP_QUIT,
	APP_ERROR
}

struct SaveStateData{
	Memory* memory;
	Cpu* cpu;
	Ppu* ppu;
}

enum AppFileStatus{
	APP_OPENING_ROM,
	APP_SAVING_STATE,
	APP_LOADING_STATE,
	APP_NORMAL
}

struct App{
	bool running;
	bool stepping;
	bool opening_rom;
	bool after_opening_rom;
	uint pending_unsupported_popup;
	uint pending_version_popup;
	double cycle_budget;
	ZString exe_path;
	SdlWindow* window;
	SdlRenderer* renderer;
	imgui::Context* ui;
	Clock last_update;
	GameBoy* gb;
	Debugger* debugger;
	MenuBar* menubar;
	AppFileStatus file_status;
	GfxCtx* gfx;
}

fn AppStatus App.init(App* app){
	mem::@atomic_store(app.pending_unsupported_popup, 0u);
	mem::@atomic_store(app.pending_version_popup, 0u);
	if (sdl3::init({.video = true, .events = true}) == false) {
		return APP_ERROR;
	}
	app.window = sdl3::createWindow("GameBoy Emulator", 1280, 720, {.hidden = false, .resizable = true});
	if (!app.window) {
		return APP_ERROR;
	}
	app.renderer = sdl3::createRenderer(app.window, null);
	if (!app.renderer) {
		return APP_ERROR;
	}
	app.ui = imgui::createContext(app.window, app.renderer);
	if (!app.ui) {
		return APP_ERROR;
	}
	imgui::enableDocking(app.ui);
	app.stepping = true;
	app.debugger = mem::new(Debugger);
	app.menubar = mem::new(MenuBar);
	app.gb = mem::new(GameBoy).init();
	app.exe_path = (ZString)sdl3::getBasePath();
	app.debugger.init(&app.gb.cpu.memory.data, app.gb.cpu.memory.data.len, app.gb.cpu, app.gb.cartridge.header());
	app.gfx = mem::new(GfxCtx).init(app.window, app.renderer, ppu::SCREEN_WIDTH, ppu::SCREEN_HEIGHT);
	if (!app.gfx) {
		return APP_ERROR;
	}
	app.last_update = clock::now();
	app.running = true;

	return APP_OK;
}

fn void App.shutdown(App* app){
	if (app.gb && app.gb.cpu) {
		app.gb.cpu.serial_out.free();
	}
	imgui::destroyContext(app.ui);
	app.ui = null;
	if (app.gfx) {
		app.gfx.destroy();
		app.gfx = null;
	}
	if (app.renderer) {
		sdl3::destroyRenderer(app.renderer);
		app.renderer = null;
	}
	if (app.window) {
		sdl3::destroyWindow(app.window);
			app.window = null;
		}
	app.running = false;
	sdl3::quit();
}

fn AppStatus App.handle_key_down(App* app, SdlScancode scancode){
	switch(scancode){
		case sdl3::SdlScancode.ESCAPE:
			app.running = false;
			return APP_QUIT;
		case sdl3::SdlScancode.P:
			app.stepping = !app.stepping;
			app.debugger.stepping = app.stepping;
			app.last_update = clock::now();
			app.cycle_budget = 0;
			if (!app.stepping) app.gb.cpu.resume_from_breakpoint();
			break;
		case sdl3::SdlScancode.N:
			if(app.stepping){
				app.gb.cpu.resume_from_breakpoint();
				app.gb.cpu.tick(app.gb);
				if (!app.gb.cpu.hit_breakpoint) io::printf("Ticked CPU one cycle\n");
			}
			break;
		case sdl3::SdlScancode.W:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, true);
			break;
		case sdl3::SdlScancode.S:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, true);
			break;
		case sdl3::SdlScancode.A:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, true);
			break;
		case sdl3::SdlScancode.D:	
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, true);
			break;
		//Left shift
		case sdl3::SdlScancode.LSHIFT:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, false);
			break;
		case sdl3::SdlScancode.SPACE:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, false);
			break;
		case sdl3::SdlScancode.Z:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, false);
			break;
		case sdl3::SdlScancode.X:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, true, false);
			break;
	}
	return APP_OK;
}

fn AppStatus App.handle_key_up(App* app, SdlScancode scancode){
	switch(scancode){
		case sdl3::SdlScancode.W:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, true);
			break;
		case sdl3::SdlScancode.S:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, true);
			break;
		case sdl3::SdlScancode.A:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, true);
			break;
		case sdl3::SdlScancode.D:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, true);
			break;
		case sdl3::SdlScancode.LSHIFT:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, false);
			break;
		case sdl3::SdlScancode.SPACE:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, false);
			break;
		case sdl3::SdlScancode.Z:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, false);
			break;
		case sdl3::SdlScancode.X:
			app.gb.joypad.on_button_pressed(app.gb.cpu, (char)scancode, false, false);
			break;
	}
	return APP_OK;
}

fn AppStatus App.handle_event(App* app){
	SdlEvent event;
	while (sdl3::pollEvent(&event)) {
		if (event.type == sdl3::SdlEventType.QUIT) {
			app.running = false;
			return APP_QUIT;
		}
		if(event.type == sdl3::SdlEventType.KEY_DOWN){
			return app.handle_key_down(event.key.scancode);
		}
		if(event.type == sdl3::SdlEventType.KEY_UP){
			return app.handle_key_up(event.key.scancode);
		}
		imgui::processEvent(app.ui, &event);
	}
	return APP_OK;
}

fn AppStatus App.update(App* app){
	Clock now = clock::now();
	if (app.file_status != APP_NORMAL) {
		app.last_update = now;
		return APP_OK;
	}
	if (app.stepping || app.gb.cpu.hit_breakpoint || app.menubar.open_file || app.menubar.file_dialog_open) {
		app.last_update = now;
		app.cycle_budget = 0;
		return APP_OK;
	}

	app.cycle_budget += (double)(long)(now - app.last_update) * CPU_CYCLES_PER_NANOSECOND;
	app.last_update = now;
	ulong cycles_run = 0;
	while (app.cycle_budget > 0 && cycles_run < MAX_CYCLES_PER_UPDATE) {
		ulong previous_clocks = app.gb.cpu.cpu_clocks;
		app.gb.run();
		if (app.gb.cpu.hit_breakpoint) {
			app.stepping = true;
			app.debugger.stepping = true;
			app.cycle_budget = 0;
			break;
		}
		ulong elapsed_clocks = app.gb.cpu.cpu_clocks - previous_clocks;
		if (elapsed_clocks == 0) break;
		cycles_run += elapsed_clocks;
		app.cycle_budget -= (double)elapsed_clocks;
	}

	if(app.gb.ppu.rendered_frame){
		app.gb.ppu.rendered_frame = false;
	}

	return APP_OK;
}

fn AppStatus App.render_frame(App* app){
	const SdlColor LIT_COLOR = {223,230,176,255};
	const SdlColor[4] COLORS = {
		{185,200,90,255},
		{131,145,0,255},
		{74,82,4,255},
		{40,44,4,255}
	};
	void* pixels = null;
	int pitch = 0;
	if (!sdl3::lockTexture(app.gfx.texture, null, &pixels, &pitch)) {
		return APP_ERROR;
	}
	defer sdl3::unlockTexture(app.gfx.texture);
	bool blank = ppu::lcdc_enable_lcd(app.gb.ppu) == 0 || app.gb.ppu.first_frame_after_lcd_enable;
	for(ushort y = 0; y < ppu::SCREEN_HEIGHT; y++){
		for(ushort x = 0; x < ppu::SCREEN_WIDTH; x++){
			ushort idx = y * ppu::SCREEN_WIDTH + x;
			char color_idx = app.gb.ppu.framebuffer[idx];
			SdlColor color = blank ? LIT_COLOR : COLORS[color_idx];
			char* base = (char*)pixels + y * pitch + x * 4;
			base[0] = color.a;
			base[1] = color.b;
			base[2] = color.g;
			base[3] = color.r;
		}
	}
	return APP_OK;
}
fn void open_file_callback(void* userdata, char** filelist, int filter) {
	App* app = (App*)userdata;
	if (!app) return;
	if (filelist && filelist[0]) {
		switch(app.file_status){
			case APP_OPENING_ROM:
				ZString rom_path = (ZString)filelist[0];
				io::printf("Selected ROM: %s\n", rom_path);
				if (app.gb.load_cartridge(rom_path.str_view()) ?? false) {
					app.gb.rom_loaded = true;
					app.debugger.init(&app.gb.cpu.memory.data, app.gb.cpu.memory.data.len, app.gb.cpu, app.gb.cartridge.header());
					app.after_opening_rom = true;
				}
				break;
			case APP_SAVING_STATE:
				//We shouldn't be opening a file while saving state
				io::eprint("APP FILE STATE IS APP_SAVING_STATE WHILE OPENING A FILE. THIS SHOULD NOT BE POSSIBLE.");
				break;
			case APP_LOADING_STATE:
				ZString load_path = (ZString)filelist[0];
				mem::@pool_init(mem, 1024)
				{
					io::printf("Loading state from file: %s\n", load_path);
					String file_name = load_path.str_view();
					bool has_state_extension = file_name.len >= 6 &&
						file_name[file_name.len - 6..].compare_to_ignore_case(".state") == 0;
					if (filter == 0 && !has_state_extension) {
						file_name = string::tformat("%s.state", file_name);
					}

					File file = file::open(file_name, "rb")!!;
					defer file.close()!!;
					if (file.size()!! != GameBoyState::size) {
						io::eprintfn("Invalid save state size: %s", file_name);
						break;
					}
					GameBoyState* loaded_state = mem::new(GameBoyState);
					defer mem::free(loaded_state);
					char[] raw_data = ((char*)loaded_state)[:GameBoyState::size];
					if (file.read(raw_data)!! != raw_data.len) {
						io::eprintfn("Incomplete save state read: %s", file_name);
						break;
					}
					if (loaded_state.version != emulator::APP_VERSION) {
						mem::@atomic_store(app.pending_version_popup, 1u);
					}
					app.gb.state = *loaded_state;
					app.gb.load_from_state();
				};
				break;
			default:
				break;
		}
	}
	app.file_status = APP_NORMAL;
}

fn void save_file_callback(void* userdata, char** filelist, int filter) {
	App* app = (App*)userdata;
	if (!app) return;
	if (filelist && filelist[0]) {
		switch(app.file_status){
			case APP_SAVING_STATE:
				ZString save_path = (ZString)filelist[0];
				mem::@pool_init(mem, 1024)
				{
					String file_name = save_path.str_view();
					bool has_state_extension = file_name.len >= 6 &&
						file_name[file_name.len - 6..].compare_to_ignore_case(".state") == 0;
					if (filter == 0 && !has_state_extension) {
						file_name = string::tformat("%s.state", file_name);
					}

					app.gb.update_state();
					char[] raw_data = ((char*)&app.gb.state)[:GameBoyState::size];


					File file = file::open(file_name, "wb")!!;
					defer file.close()!!;
					file.write(raw_data)!!;
				};
				break;
			default:
				break;
		}
	}
	app.file_status = APP_NORMAL;
}


fn AppStatus App.render(App* app){
	if (!app.renderer || !app.ui || !app.gfx || !app.gfx.texture) {
		sdl3::setError("App renderer, ImGui context or Game Boy texture is not initialized");
		return APP_ERROR;
	}
	if (app.render_frame() != APP_OK) {
		return APP_ERROR;
	}
	if (!imgui::newFrame(app.ui)) {
		return APP_ERROR;
	}
	uint dockspace = imgui::dockSpaceOverViewport(app.ui);
	imgui::setNextWindowDockID(app.ui, dockspace);
	if (imgui::begin(app.ui, "Game Boy")) {

		float width,height;
		imgui::getContentRegionAvail(app.ui, &width, &height);
		float dx = (width - ppu::SCREEN_WIDTH * ppu::RENDER_SCALE) / 2;
		float dy = (height - ppu::SCREEN_HEIGHT * ppu::RENDER_SCALE) / 2;
		if (dx > 0) imgui::setCursorPosX(app.ui, imgui::getCursorPosX(app.ui) + dx);
		if (dy > 0) imgui::setCursorPosY(app.ui, imgui::getCursorPosY(app.ui) + dy);
		imgui::image(app.ui, app.gfx.texture, ppu::SCREEN_WIDTH * ppu::RENDER_SCALE, ppu::SCREEN_HEIGHT * ppu::RENDER_SCALE);
	}
	imgui::end(app.ui);
	//This (atleast to my understanding) avoids a crash if you try to open a popup in the file callback (callback seems to run on separate thread)
	if (app.after_opening_rom) {
		app.after_opening_rom = false;
		if (app.gb.cartridge.type_info.type != NO_MBC && app.gb.cartridge.type_info.type != MBC1) {
			imgui::openPopup(app.ui, "unsupported_type");
		}
	}
	if (imgui::beginPopup(app.ui, "unsupported_type")) {
		imgui::text(app.ui, "Warning: Unsupported Cartridge Type. The emulator may not function correctly with this cartridge.");
		imgui::endPopup(app.ui);
	}
	if (imgui::beginPopup(app.ui, "state_version_mismatch")) {
		imgui::text(app.ui, "Loaded state version mismatch, expect issues.");
		imgui::endPopup(app.ui);
	}

	if (app.debugger) {
		imgui::setNextWindowDockID(app.ui, dockspace);
		app.debugger.draw(app.ui, app.gb);
	}
	if (app.menubar) {
		imgui::setNextWindowDockID(app.ui, dockspace);
		app.menubar.draw(app.ui);
		if (app.menubar.open_file) {
			app.menubar.open_file = false;
			app.file_status = APP_OPENING_ROM;
			SdlDialogFileFilter[] filters = {
				{"GameBoy ROM files", "gb"},
				{"All files", "*"}
			};
			sdl3::showOpenFileDialog(&open_file_callback, app, app.window, filters, 2, app.exe_path, false);
		}
		if(app.gb.rom_loaded){
			if(app.menubar.save_state) {
				app.menubar.save_state = false;
				app.file_status = APP_SAVING_STATE;
				SdlDialogFileFilter[] filters = {
					{"Save State Files", "state"},
					{"All files", "*"}
				};
				sdl3::showSaveFileDialog(&save_file_callback, app, app.window, filters, 2, app.exe_path);
			}
			if (app.menubar.load_state) {
				app.menubar.load_state = false;
				app.file_status = APP_LOADING_STATE;
				SdlDialogFileFilter[] filters = {
					{"Save State Files", "state"},
					{"All files", "*"}
				};
				sdl3::showOpenFileDialog(&open_file_callback, app, app.window, filters, 2, app.exe_path, false);
			}
		}
	}

	if (!sdl3::setRenderDrawColor(app.renderer, 0, 0, 0, 255) ||
		!sdl3::renderClear(app.renderer) ||
		!imgui::render(app.ui) ||
		!sdl3::renderPresent(app.renderer)) {
		return APP_ERROR;
	}
	return APP_OK;
}