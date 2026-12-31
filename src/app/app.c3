module emulator::app;
import emulator::timer;
import emulator::memory;
import emulator::cpu;
import emulator::gameboy;
import emulator::app::gfx;
import emulator::apu;
import emulator::ppu;
import emulator::imgui::settings;
import emulator::imgui::debugger;
import emulator::imgui::menubar;
import sdl3;
import imgui;


import std::io;
import std::core::dstring;
import std::time;
import std::time::clock;



Path app_path;

SdlDialogFileFilter[2] rom_filters = {
	{"GameBoy ROM files", "gb"},
	{"All files", "*"}
};
SdlDialogFileFilter[2] state_filters = {
	{"Save State Files", "state"},
	{"All files", "*"}
};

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
	Settings* settings;
	bool running;
	bool stepping;
	bool opening_rom;
	bool after_opening_rom;
	bool no_resource_path;
	bool quit_after_dialog;
	
	double cycle_budget;
	ZString exe_path;
	Clock last_update;
	AppFileStatus file_status;
	uint dialog_failure_event;
	GameBoy* gb;
	Debugger* debugger;
	MenuBar* menubar;
	GfxCtx* gfx;
	SdlWindow* window;
	SdlRenderer* renderer;
	imgui::Context* ui;
}

fn AppStatus App.init(App* app){
	if (sdl3::init({.video = true, .events = true, .audio = true}) == false) {
		return APP_ERROR;
	}
	app.dialog_failure_event = sdl3::registerEvents(1);
	if (app.dialog_failure_event == 0xFFFFFFFF) {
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
	app.settings = mem::new(Settings);
	app.load_settings();
	app.gb = mem::new(GameBoy).init();
	app.exe_path = (ZString)sdl3::getBasePath();
	app.debugger.init(&app.gb.cpu.memory.data, app.gb.cpu.memory.data.len, app.gb.cpu, null);
	app.gfx = mem::new(GfxCtx).init(app.window, app.renderer, ppu::SCREEN_WIDTH, ppu::SCREEN_HEIGHT);
	if (!app.gfx) {
		return APP_ERROR;
	}
	app.last_update = clock::now();
	app.running = true;
	app.file_status = APP_NORMAL;
	app_path = (Path)((ZString)sdl3::getBasePath()).str_view();
	//Look for a folder called resources 
	app_path =app_path.append(mem,"/resources")!!;
	app.no_resource_path = !io::path::exists(app_path);
	io::printfn("Resources: %d", app.no_resource_path);
	
	sdl3::setAudioStreamGain(app.gb.cpu.apu.audio_stream, app.settings.volume);
	

	return APP_OK;
}

fn void App.shutdown(App* app){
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
	if (app.debugger) {
		mem::free(app.debugger.mem_editor.breakpoints);
		mem::free(app.debugger);
		app.debugger = null;
	}
	mem::free(app.menubar);
	app.menubar = null;
	app.save_settings();
	mem::free(app.settings);
	app.settings = null;
	if (app.gb) {
		app.gb.destroy();
		app.gb = null;
	}
	if (app_path.ptr) app_path.free(mem);
	app_path = {};
	app.running = false;
	sdl3::quit();
}

fn AppStatus App.handle_key_down(App* app, SdlScancode scancode){
	switch(scancode){
		case sdl3::SdlScancode.ESCAPE:
			if (app.file_status != APP_NORMAL) {
				app.quit_after_dialog = true;
				return APP_OK;
			}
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
			if(app.stepping && app.gb.rom_loaded){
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
		if ((uint)event.type == app.dialog_failure_event) {
			app.file_status = APP_NORMAL;
			if (app.quit_after_dialog) app.running = false;
			continue;
		}
		if (event.type == sdl3::SdlEventType.QUIT) {
			if (app.file_status != APP_NORMAL) {
				app.quit_after_dialog = true;
				continue;
			}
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
	if (!app.gb.rom_loaded || app.stepping || app.gb.cpu.hit_breakpoint || app.menubar.open_file || app.menubar.file_dialog_open) {
		app.last_update = now;
		app.cycle_budget = 0;
		return APP_OK;
	}

	if(app.settings.volume_changed){
		sdl3::setAudioStreamGain(app.gb.cpu.apu.audio_stream, app.settings.volume);
		io::printf("Volume changed to %f\n", app.settings.volume);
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
struct DialogResult {
	App* app;
	char** filelist;
	int filter;
}

fn void open_file_on_main_thread(void* userdata) {
	DialogResult* result = (DialogResult*)userdata;
	App* app = result.app;
	char** filelist = result.filelist;
	int filter = result.filter;
	defer {
		app.file_status = APP_NORMAL;
		if (app.quit_after_dialog) app.running = false;
	}
	if (app.quit_after_dialog) return;
	if (filelist && filelist[0]) {
		switch(app.file_status){
			case APP_OPENING_ROM:
				ZString rom_path = (ZString)filelist[0];
				if (app.gb.load_cartridge(rom_path.str_view()) ?? false) {
					app.gb.rom_loaded = true;
					app.debugger.init(&app.gb.cpu.memory.data, app.gb.cpu.memory.data.len, app.gb.cpu, app.gb.cartridge.header());
					app.after_opening_rom = true;
				}
				break;
			case APP_SAVING_STATE:
				io::eprint("APP FILE STATE IS APP_SAVING_STATE WHILE OPENING A FILE. THIS SHOULD NOT BE POSSIBLE.");
				break;
			case APP_LOADING_STATE:
				ZString load_path = (ZString)filelist[0];
				mem::@pool()
				{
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
					app.gb.state = *loaded_state;
					app.gb.load_from_state();
				};
				break;
			default:
				break;
		}
	}
}

fn void save_file_on_main_thread(void* userdata) {
	DialogResult* result = (DialogResult*)userdata;
	App* app = result.app;
	char** filelist = result.filelist;
	int filter = result.filter;
	defer {
		app.file_status = APP_NORMAL;
		if (app.quit_after_dialog) app.running = false;
	}
	if (app.quit_after_dialog) return;
	if (filelist && filelist[0]) {
		switch(app.file_status){
			case APP_SAVING_STATE:
				ZString save_path = (ZString)filelist[0];
				mem::@pool()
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
}

fn void open_file_callback(void* userdata, char** filelist, int filter) {
	if (!filelist) sdl3::logError((int)sdl3::SdlLogCategory.APPLICATION, "Open dialog failed: %s", sdl3::getError());
	DialogResult result = { (App*)userdata, filelist, filter };
	// Wait so SDL's file list and the stack-allocated result remain valid.
	if (!sdl3::runOnMainThread(&open_file_on_main_thread, &result, true)) {
		dialog_dispatch_failed(result.app);
	}
}

fn void save_file_callback(void* userdata, char** filelist, int filter) {
	if (!filelist) sdl3::logError((int)sdl3::SdlLogCategory.APPLICATION, "Save dialog failed: %s", sdl3::getError());
	DialogResult result = { (App*)userdata, filelist, filter };
	if (!sdl3::runOnMainThread(&save_file_on_main_thread, &result, true)) {
		dialog_dispatch_failed(result.app);
	}
}

fn void dialog_dispatch_failed(App* app) {
	sdl3::logError((int)sdl3::SdlLogCategory.APPLICATION, "Could not dispatch dialog result: %s", sdl3::getError());
	SdlEvent event;
	event.user.type = app.dialog_failure_event;
	if (!sdl3::pushEvent(&event)) {
		sdl3::logError((int)sdl3::SdlLogCategory.APPLICATION, "Could not report dialog failure: %s", sdl3::getError());
	}
}

fn void App.load_settings(App* app){
	//Check for file existence before attempting to read. If the file does not exist, create it with default settings.
	if (!file::exists("settings.cfg")) {
		app.save_settings();
	}
	File file = file::open("settings.cfg", "rb")!!;
	defer file.close()!!;
	file.read(((char*)app.settings)[:Settings::size])!!;
	app.settings.settings_open = false;
}

fn void App.save_settings(App* app){
	if (!app.settings) return;
	// Save settings to a file or persistent storage here
	File file = file::open("settings.cfg", "wb")!!;
	defer file.close()!!;
	file.write(((char*)app.settings)[:Settings::size])!!;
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
		if (app.gb.cartridge && !app.gb.cartridge.supported) {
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
	if (app.settings) {
		app.settings.draw(app.ui);
	}
	if (app.menubar) {
		imgui::setNextWindowDockID(app.ui, dockspace);
		app.menubar.draw(app.ui);
		if (app.menubar.open_file && app.file_status == APP_NORMAL) {
			app.menubar.open_file = false;
			app.file_status = APP_OPENING_ROM;
			sdl3::showOpenFileDialog(&open_file_callback, app, app.window, &rom_filters, 2, app.exe_path, false);
		}
		if(app.menubar.settings_open) {
			app.menubar.settings_open = false;
			app.settings.settings_open = true;
		}
		if(app.gb.rom_loaded){
			if(app.menubar.save_state && app.file_status == APP_NORMAL) {
				app.menubar.save_state = false;
				app.file_status = APP_SAVING_STATE;
				sdl3::showSaveFileDialog(&save_file_callback, app, app.window, &state_filters, 2, app.exe_path);
			}
			if (app.menubar.load_state && app.file_status == APP_NORMAL) {
				app.menubar.load_state = false;
				app.file_status = APP_LOADING_STATE;
				sdl3::showOpenFileDialog(&open_file_callback, app, app.window, &state_filters, 2, app.exe_path, false);
			}
		}
	}

	if (app.no_resource_path) {
		app.no_resource_path = false;
		imgui::openPopup(app.ui, "no_resource_path_popup");
	}
	if (imgui::beginPopup(app.ui, "no_resource_path_popup")) {
		imgui::text(app.ui, "Resources folder not found, save files may not load.");
		imgui::endPopup(app.ui);
	}

	if (!sdl3::setRenderDrawColor(app.renderer, 0, 0, 0, 255) ||
		!sdl3::renderClear(app.renderer) ||
		!imgui::render(app.ui) ||
		!sdl3::renderPresent(app.renderer)) {
		return APP_ERROR;
	}
	return APP_OK;
}