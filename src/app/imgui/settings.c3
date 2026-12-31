module emulator::imgui::settings;
import imgui;
import std::io;
struct Settings {
	bool settings_open;
	bool enable_sound;
	bool volume_changed;
	float volume;
}

fn void Settings.draw(Settings* settings, imgui::Context* ui){
	if (!settings.settings_open) return;
	imgui::setNextWindowSize(ui, 400, 200);

	imgui::begin(ui, "Settings", &settings.settings_open);
	imgui::checkbox(ui, "Enable Sound", &settings.enable_sound);
	settings.volume_changed = imgui::sliderFloat(ui, "Volume", &settings.volume, 0.0, 1.0);
	imgui::end(ui);
}