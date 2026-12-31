module emulator::imgui::menubar;
import imgui;
import std::io;
struct MenuBar
{
	bool open_file;
	bool save_state;
	bool load_state;
	bool file_dialog_open;
	bool settings_open;
}


fn void MenuBar.draw(MenuBar* menubar, imgui::Context* ui){
	imgui::beginMainMenuBar(ui);
	menubar.file_dialog_open=imgui::beginMenu(ui, "File");
	if (menubar.file_dialog_open) {
		menubar.open_file=imgui::menuItem(ui, "Open ROM", "", null, true);
		menubar.save_state=imgui::menuItem(ui, "Save State", "", null, true);
		menubar.load_state=imgui::menuItem(ui, "Load State", "", null, true);
		imgui::endMenu(ui);
	}
	menubar.settings_open=imgui::menuItem(ui, "Settings", "", null, true);
	imgui::endMainMenuBar(ui);
}