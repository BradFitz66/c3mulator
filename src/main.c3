module emulator;

import std::io;
import sdl3;
import emulator::cpu;
import emulator::app;
import emulator::gameboy;
import emulator::instructions;


const int APP_VERSION = 1;
const String APP_WATERMARK = "C3mulator";


fn int main(String[] args)
{
	App* app = mem::new(App);
	defer mem::free(app);

	defer App.shutdown(app);
	AppStatus status = App.init(app);

	if (status != APP_OK) {	
		io::eprintfn("App initialization failed: %s", (ZString)sdl3::getError());
		return -1;
	}

	while (app.running && status == APP_OK){
		@pool() {
			status = App.handle_event(app);
			status = App.update(app);
			status = App.render(app);
		};
	}
	
    return 0;
}
