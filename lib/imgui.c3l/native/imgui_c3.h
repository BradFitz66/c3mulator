#ifndef IMGUI_C3_H
#define IMGUI_C3_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct SDL_Window SDL_Window;
typedef struct SDL_Renderer SDL_Renderer;
typedef struct SDL_Texture SDL_Texture;
typedef union SDL_Event SDL_Event;
typedef struct C3ImGuiContext C3ImGuiContext;
typedef struct C3ImGuiVec2 { float x, y; } C3ImGuiVec2;
typedef struct C3ImGuiIO
{
    C3ImGuiVec2 display_size, display_framebuffer_scale, mouse_pos;
    float delta_time, framerate;
    bool want_capture_mouse, want_capture_keyboard, want_text_input;
} C3ImGuiIO;
typedef struct C3ImGuiLayout
{
    C3ImGuiVec2 cursor, window_pos, window_size, available, mouse;
} C3ImGuiLayout;
typedef struct C3ImGuiStyleMetrics
{
    float line_height, frame_height, line_spacing, scrollbar_size;
    float window_padding_x, frame_padding_x, item_spacing_y, inner_spacing_x;
    uint32_t text, text_disabled, border, frame_bg, text_selected_bg;
} C3ImGuiStyleMetrics;
typedef struct C3ImGuiInputState { int cursor, selection_start, selection_end, text_length; } C3ImGuiInputState;
typedef int (*C3ImGuiInputCallback)(void* data, void* user_data);
typedef void (*C3ImGuiRowCallback)(int start, int end, void* user_data);

#ifdef __cplusplus
extern "C" {
#endif

C3ImGuiContext* c3_imgui_create_context(SDL_Window* window, SDL_Renderer* renderer);
void c3_imgui_destroy_context(C3ImGuiContext* context);
bool c3_imgui_process_event(C3ImGuiContext* context, const SDL_Event* event);
bool c3_imgui_new_frame(C3ImGuiContext* context);
bool c3_imgui_render(C3ImGuiContext* context);
void c3_imgui_disable_ini_file(C3ImGuiContext* context);
void c3_imgui_enable_docking(C3ImGuiContext* context, bool enabled);
uint32_t c3_imgui_dock_space_over_viewport(C3ImGuiContext* context, uint32_t id, uint32_t flags);
void c3_imgui_next_window_dock_id(C3ImGuiContext* context, uint32_t id, int condition);
uint32_t c3_imgui_window_dock_id(C3ImGuiContext* context);
bool c3_imgui_window_docked(C3ImGuiContext* context);
bool c3_imgui_wants_mouse(C3ImGuiContext* context);
bool c3_imgui_wants_keyboard(C3ImGuiContext* context);
bool c3_imgui_wants_text_input(C3ImGuiContext* context);
void c3_imgui_get_io(C3ImGuiContext* context, C3ImGuiIO* out);
void c3_imgui_show_demo_window(C3ImGuiContext* context, bool* open);
void c3_imgui_set_next_window_size(C3ImGuiContext* context, float width, float height);
bool c3_imgui_begin(C3ImGuiContext* context, const char* name, bool* open, uint32_t flags);
void c3_imgui_end(C3ImGuiContext* context);
void c3_imgui_text(C3ImGuiContext* context, const char* text, size_t length);
bool c3_imgui_button(C3ImGuiContext* context, const char* label, float width, float height);
bool c3_imgui_checkbox(C3ImGuiContext* context, const char* label, bool* value);
bool c3_imgui_slider_int(C3ImGuiContext* context, const char* label, int* value, int min, int max);
bool c3_imgui_slider_float(C3ImGuiContext* context, const char* label, float* value, float min, float max);
bool c3_imgui_input_text(C3ImGuiContext* context, const char* label, char* buffer, size_t capacity);
void c3_imgui_separator(C3ImGuiContext* context);
void c3_imgui_same_line(C3ImGuiContext* context, float offset, float spacing);
void c3_imgui_image(C3ImGuiContext* context, SDL_Texture* texture, float width, float height);

void c3_imgui_get_layout(C3ImGuiContext*, C3ImGuiLayout*);
void c3_imgui_get_style_metrics(C3ImGuiContext*, C3ImGuiStyleMetrics*);
float c3_imgui_calc_text_width(C3ImGuiContext*, const char*);
void c3_imgui_window_constraints(C3ImGuiContext*, float, float, float, float);
void c3_imgui_window_size(C3ImGuiContext*, float, float);
bool c3_imgui_begin_child(C3ImGuiContext*, const char*, float, float, uint32_t);
void c3_imgui_end_child(C3ImGuiContext*);
void c3_imgui_scroll_y(C3ImGuiContext*, float);
void c3_imgui_push_style_var2(C3ImGuiContext*, int, float, float);
void c3_imgui_pop_style_var(C3ImGuiContext*, int);
void c3_imgui_cursor_x(C3ImGuiContext*, float);
void c3_imgui_cursor_y(C3ImGuiContext*, float);
void c3_imgui_cursor_screen(C3ImGuiContext*, float, float);
void c3_imgui_dummy(C3ImGuiContext*, float, float);
void c3_imgui_push_id(C3ImGuiContext*, size_t);
void c3_imgui_pop_id(C3ImGuiContext*);
void c3_imgui_keyboard_focus(C3ImGuiContext*);
void c3_imgui_item_width(C3ImGuiContext*, float);
bool c3_imgui_item_hovered(C3ImGuiContext*);
bool c3_imgui_item_active(C3ImGuiContext*);
bool c3_imgui_mouse_clicked(C3ImGuiContext*, int);
bool c3_imgui_mouse_released(C3ImGuiContext*, int);
bool c3_imgui_mouse_rect(C3ImGuiContext*, float, float, float, float);
bool c3_imgui_window_hovered(C3ImGuiContext*, bool);
bool c3_imgui_key_pressed(C3ImGuiContext*, int);
bool c3_imgui_invisible_button(C3ImGuiContext*, const char*, float, float);
void c3_imgui_open_popup(C3ImGuiContext*, const char*);
bool c3_imgui_begin_popup(C3ImGuiContext*, const char*);
void c3_imgui_end_popup(C3ImGuiContext*);
bool c3_imgui_drag_int(C3ImGuiContext*, const char*, int*, float, int, int, const char*);
bool c3_imgui_begin_combo(C3ImGuiContext*, const char*, const char*);
void c3_imgui_end_combo(C3ImGuiContext*);
bool c3_imgui_selectable(C3ImGuiContext*, const char*, bool);
void c3_imgui_align_text(C3ImGuiContext*);
void c3_imgui_draw_line(C3ImGuiContext*, float, float, float, float, uint32_t);
void c3_imgui_draw_rect(C3ImGuiContext*, float, float, float, float, uint32_t);
void c3_imgui_draw_text(C3ImGuiContext*, float, float, uint32_t, const char*, size_t);
void c3_imgui_text_colored(C3ImGuiContext*, uint32_t, const char*, size_t);
void c3_imgui_clip_rows(C3ImGuiContext*, int, float, int, C3ImGuiRowCallback, void*);
bool c3_imgui_input_text_ex(C3ImGuiContext*, const char*, char*, size_t, uint32_t, C3ImGuiInputCallback, void*);
void c3_imgui_input_state(void*, C3ImGuiInputState*);
void c3_imgui_input_replace(void*, const char*);
void c3_imgui_input_selection(void*, int, int, int);
void c3_imgui_push_style_color(C3ImGuiContext*, int, uint32_t);
void c3_imgui_pop_style_color(C3ImGuiContext*, int);
void c3_imgui_indent(C3ImGuiContext*, float);
void c3_imgui_unindent(C3ImGuiContext*, float);
bool c3_imgui_collapsing_header(C3ImGuiContext*, const char*, int);
bool c3_imgui_begin_mainmenu_bar(C3ImGuiContext*);
void c3_imgui_end_mainmenu_bar(C3ImGuiContext*);
bool c3_imgui_menu_item(C3ImGuiContext*, const char*, const char*, bool*, bool);
bool c3_imgui_begin_menu(C3ImGuiContext*, const char*, bool);
void c3_imgui_end_menu(C3ImGuiContext*);
bool c3_imgui_input_text_multiline(C3ImGuiContext*, const char*, char*, size_t, float, float, uint32_t, C3ImGuiInputCallback, void*);
void c3_imgui_get_content_region_avail(C3ImGuiContext*, float*, float*);
int c3_imgui_get_cursor_pos_x(C3ImGuiContext*);
int c3_imgui_get_cursor_pos_y(C3ImGuiContext*);
#ifdef __cplusplus
}
#endif

#endif
