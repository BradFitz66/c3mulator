module imgui;

import sdl3;

typedef Context = void;

struct Vec2 { float x, y; }
struct Io
{
	Vec2 display_size, display_framebuffer_scale, mouse_pos;
	float delta_time, framerate;
	bool want_capture_mouse, want_capture_keyboard, want_text_input;
}
struct Layout
{
	Vec2 cursor, window_pos, window_size, available, mouse;
}
struct StyleMetrics
{
	float line_height, frame_height, line_spacing, scrollbar_size;
	float window_padding_x, frame_padding_x, item_spacing_y, inner_spacing_x;
	uint text, text_disabled, border, frame_bg, text_selected_bg;
}
bitstruct WindowFlags : uint
{
	bool no_move : 2;
	bool no_scrollbar : 3;
	bool no_nav_inputs : 16;
	bool no_nav_focus : 17;
}

bitstruct ImGuiTreeNodeFlags : uint
{
	bool selected : 0;
	bool framed : 1;
	bool allow_overlap : 2;
	bool no_tree_push_on_open : 3;
	bool no_auto_open_on_log : 4;
	bool default_open : 5;
	bool open_on_double_click : 6;
	bool open_on_arrow : 7;
	bool leaf : 8;
	bool bullet : 9;
	bool frame_padding : 10;
	bool span_avail_width : 11;
	bool span_full_width : 12;
	bool span_label_width : 13;
	bool span_all_columns : 14;
	bool label_span_all_columns : 15;
	bool nav_left_jumps_to_parent : 17;
	bool draw_lines_none : 18;
	bool draw_lines_full : 19;
	bool draw_lines_to_nodes : 20;
}
const ImGuiTreeNodeFlags TREE_NODE_NONE = {};
const ImGuiTreeNodeFlags TREE_NODE_COLLAPSING_HEADER = {
	.framed = true, .no_tree_push_on_open = true, .no_auto_open_on_log = true
};

bitstruct DockNodeFlags : uint
{
	bool keep_alive_only : 0;
	bool no_docking_over_central_node : 2;
	bool passthru_central_node : 3;
	bool no_docking_split : 4;
	bool no_resize : 5;
	bool auto_hide_tab_bar : 6;
	bool no_undocking : 7;
}
constdef Condition : CInt { ALWAYS = 1, ONCE = 2, FIRST_USE_EVER = 4, APPEARING = 8 }
bitstruct InputTextFlags : uint
{
	bool chars_hexadecimal : 1;
	bool enter_returns_true : 6;
	bool read_only : 9;
	bool always_overwrite : 11;
	bool auto_select_all : 12;
	bool no_horizontal_scroll : 15;
	bool callback_always : 20;
	bool word_wrap : 24;
}
enum StyleVar : int { FRAME_PADDING, ITEM_SPACING }
enum Col : int
{
    TEXT,
    TEXT_DISABLED,
    WINDOW_BG,
    CHILD_BG,
    POPUP_BG,
    BORDER,
    BORDER_SHADOW,
    FRAME_BG,
    FRAME_BG_HOVERED,
    FRAME_BG_ACTIVE
}
constdef Key : CInt { LEFT_ARROW = 513, RIGHT_ARROW, UP_ARROW, DOWN_ARROW }
typedef InputTextCallbackData = void;
struct InputTextState { int cursor, selection_start, selection_end, text_length; }
alias InputTextCallback = fn int(InputTextCallbackData* data, void* user_data);
alias RowCallback = fn void(int start, int end, void* user_data);

extern fn Context* createContext(SdlWindow* window, SdlRenderer* renderer) @cname("c3_imgui_create_context");
extern fn void destroyContext(Context* context) @cname("c3_imgui_destroy_context");
extern fn bool processEvent(Context* context, SdlEvent* event) @cname("c3_imgui_process_event");
extern fn bool newFrame(Context* context) @cname("c3_imgui_new_frame");
extern fn bool render(Context* context) @cname("c3_imgui_render");
extern fn void disableIniFile(Context* context) @cname("c3_imgui_disable_ini_file");
extern fn void enableDocking(Context* context, bool enabled = true) @cname("c3_imgui_enable_docking");
extern fn uint dockSpaceOverViewport(Context* context, uint id = 0, DockNodeFlags flags = {}) @cname("c3_imgui_dock_space_over_viewport");
extern fn void setNextWindowDockID(Context* context, uint id, Condition condition = Condition.FIRST_USE_EVER) @cname("c3_imgui_next_window_dock_id");
extern fn uint getWindowDockID(Context* context) @cname("c3_imgui_window_dock_id");
extern fn bool isWindowDocked(Context* context) @cname("c3_imgui_window_docked");

extern fn bool wantsMouse(Context* context) @cname("c3_imgui_wants_mouse");
extern fn bool wantsKeyboard(Context* context) @cname("c3_imgui_wants_keyboard");
extern fn bool wantsTextInput(Context* context) @cname("c3_imgui_wants_text_input");
extern fn void getIOSnapshot(Context* context, Io* io) @cname("c3_imgui_get_io");
fn Io getIO(Context* context)
{
	Io io;
	getIOSnapshot(context, &io);
	return io;
}

extern fn void showDemoWindow(Context* context, bool* open = null) @cname("c3_imgui_show_demo_window");
extern fn void setNextWindowSize(Context* context, float width, float height) @cname("c3_imgui_set_next_window_size");
extern fn bool begin(Context* context, ZString name, bool* open = null, WindowFlags flags = {}) @cname("c3_imgui_begin");
extern fn void end(Context* context) @cname("c3_imgui_end");
extern fn void textUnformatted(Context* context, char* text, usz length) @cname("c3_imgui_text");

fn void text(Context* context, String value)
{
	textUnformatted(context, value.ptr, value.len);
}

extern fn bool button(Context* context, ZString label, float width = 0, float height = 0) @cname("c3_imgui_button");
extern fn bool checkbox(Context* context, ZString label, bool* value) @cname("c3_imgui_checkbox");
extern fn bool sliderInt(Context* context, ZString label, int* value, int min, int max) @cname("c3_imgui_slider_int");
extern fn bool sliderFloat(Context* context, ZString label, float* value, float min, float max) @cname("c3_imgui_slider_float");
extern fn bool inputText(Context* context, ZString label, char* buffer, usz capacity) @cname("c3_imgui_input_text");
extern fn void separator(Context* context) @cname("c3_imgui_separator");
extern fn void sameLine(Context* context, float offset = 0, float spacing = -1) @cname("c3_imgui_same_line");
extern fn void image(Context* context, SdlTexture* texture, float width, float height) @cname("c3_imgui_image");

extern fn void getLayout(Context* context, Layout* layout) @cname("c3_imgui_get_layout");
extern fn void getStyleMetrics(Context* context, StyleMetrics* style) @cname("c3_imgui_get_style_metrics");
extern fn float calcTextWidth(Context* context, ZString text) @cname("c3_imgui_calc_text_width");
extern fn void setNextWindowSizeConstraints(Context* context, float min_x, float min_y, float max_x, float max_y) @cname("c3_imgui_window_constraints");
extern fn void setWindowSize(Context* context, float width, float height) @cname("c3_imgui_window_size");
extern fn bool beginChild(Context* context, ZString id, float width = 0, float height = 0, WindowFlags flags = {}) @cname("c3_imgui_begin_child");
extern fn void endChild(Context* context) @cname("c3_imgui_end_child");
extern fn bool beginMainMenuBar(Context* context) @cname("c3_imgui_begin_mainmenu_bar");
extern fn void endMainMenuBar(Context* context) @cname("c3_imgui_end_mainmenu_bar");
extern fn bool beginMenu(Context* context, ZString label, bool enabled = true) @cname("c3_imgui_begin_menu");
extern fn void endMenu(Context* context) @cname("c3_imgui_end_menu");
extern fn bool menuItem(Context* context, ZString label, ZString shortcut = "", bool* p_selected, bool enabled = true) @cname("c3_imgui_menu_item");
extern fn void setScrollY(Context* context, float y) @cname("c3_imgui_scroll_y");
extern fn void pushStyleVar2(Context* context, StyleVar variable, float x, float y) @cname("c3_imgui_push_style_var2");
extern fn void popStyleVar(Context* context, int count = 1) @cname("c3_imgui_pop_style_var");
extern fn void setCursorPosX(Context* context, float x) @cname("c3_imgui_cursor_x");
extern fn void setCursorPosY(Context* context, float y) @cname("c3_imgui_cursor_y");
extern fn void setCursorScreenPos(Context* context, float x, float y) @cname("c3_imgui_cursor_screen");
extern fn void dummy(Context* context, float width, float height) @cname("c3_imgui_dummy");
extern fn void pushId(Context* context, usz id) @cname("c3_imgui_push_id");
extern fn void popId(Context* context) @cname("c3_imgui_pop_id");
extern fn void setKeyboardFocusHere(Context* context) @cname("c3_imgui_keyboard_focus");
extern fn void setNextItemWidth(Context* context, float width) @cname("c3_imgui_item_width");
extern fn bool isItemHovered(Context* context) @cname("c3_imgui_item_hovered");
extern fn bool isItemActive(Context* context) @cname("c3_imgui_item_active");
extern fn bool isMouseClicked(Context* context, int button = 0) @cname("c3_imgui_mouse_clicked");
extern fn bool isMouseReleased(Context* context, int button = 0) @cname("c3_imgui_mouse_released");
extern fn bool isMouseHoveringRect(Context* context, float x1, float y1, float x2, float y2) @cname("c3_imgui_mouse_rect");
extern fn bool isWindowHovered(Context* context, bool include_children = false) @cname("c3_imgui_window_hovered");
extern fn bool isKeyPressed(Context* context, Key key) @cname("c3_imgui_key_pressed");
extern fn bool invisibleButton(Context* context, ZString id, float width, float height) @cname("c3_imgui_invisible_button");
extern fn void openPopup(Context* context, ZString id) @cname("c3_imgui_open_popup");
extern fn bool beginPopup(Context* context, ZString id) @cname("c3_imgui_begin_popup");
extern fn void endPopup(Context* context) @cname("c3_imgui_end_popup");
extern fn bool dragInt(Context* context, ZString label, int* value, float speed, int min, int max, ZString format) @cname("c3_imgui_drag_int");
extern fn bool beginCombo(Context* context, ZString label, ZString preview) @cname("c3_imgui_begin_combo");
extern fn void endCombo(Context* context) @cname("c3_imgui_end_combo");
extern fn bool selectable(Context* context, ZString label, bool selected) @cname("c3_imgui_selectable");
extern fn void alignTextToFramePadding(Context* context) @cname("c3_imgui_align_text");
extern fn void drawLine(Context* context, float x1, float y1, float x2, float y2, uint color) @cname("c3_imgui_draw_line");
extern fn void drawRectFilled(Context* context, float x1, float y1, float x2, float y2, uint color) @cname("c3_imgui_draw_rect");
extern fn void drawTextRaw(Context* context, float x, float y, uint color, char* text, usz length) @cname("c3_imgui_draw_text");
extern fn void textColoredRaw(Context* context, uint color, char* text, usz length) @cname("c3_imgui_text_colored");
fn void drawText(Context* context, float x, float y, uint color, String value)
{
	drawTextRaw(context, x, y, color, value.ptr, value.len);
}
fn void textColored(Context* context, uint color, String value)
{
	textColoredRaw(context, color, value.ptr, value.len);
}
extern fn void clipRows(Context* context, int count, float height, int include_row, RowCallback callback, void* user_data) @cname("c3_imgui_clip_rows");
extern fn bool inputTextEx(Context* context, ZString label, char* buffer, usz capacity, InputTextFlags flags, InputTextCallback callback = null, void* user_data = null) @cname("c3_imgui_input_text_ex");
extern fn void getInputTextState(InputTextCallbackData* data, InputTextState* state) @cname("c3_imgui_input_state");
extern fn void replaceInputText(InputTextCallbackData* data, ZString text) @cname("c3_imgui_input_replace");
extern fn void setInputTextSelection(InputTextCallbackData* data, int start, int end, int cursor) @cname("c3_imgui_input_selection");

extern fn void pushStyleColor(Context* ui, Col index, uint color) @cname("c3_imgui_push_style_color");
extern fn void popStyleColor(Context* ui, int count = 1) @cname("c3_imgui_pop_style_color");

extern fn void indent(Context* context, float indent_w) @cname("c3_imgui_indent");
extern fn void unindent(Context* context, float indent_w) @cname("c3_imgui_unindent");
extern fn bool collapsingHeader(Context* context, ZString label, ImGuiTreeNodeFlags flags) @cname("c3_imgui_collapsing_header");
extern fn bool inputTextMultiline(Context* context, ZString label, char* buffer, usz capacity, float width, float height, InputTextFlags flags, InputTextCallback callback = null, void* user_data = null) @cname("c3_imgui_input_text_multiline");
extern fn void getContentRegionAvail(Context* context, float* width, float* height) @cname("c3_imgui_get_content_region_avail");
extern fn int getCursorPosX(Context* context) @cname("c3_imgui_get_cursor_pos_x");
extern fn int getCursorPosY(Context* context) @cname("c3_imgui_get_cursor_pos_y");
