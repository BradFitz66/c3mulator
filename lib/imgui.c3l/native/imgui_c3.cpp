#include "imgui_c3.h"
#include "imgui.h"
#include "imgui_impl_sdl3.h"
#include "imgui_impl_sdlrenderer3.h"
#include <SDL3/SDL.h>
#include <stdint.h>

struct C3ImGuiContext
{
    ImGuiContext* imgui;
    SDL_Renderer* renderer;
    bool frame_started;
};

static void select_context(C3ImGuiContext* context)
{
    IM_ASSERT(context != nullptr);
    ImGui::SetCurrentContext(context->imgui);
}

static void select_frame(C3ImGuiContext* context)
{
    select_context(context);
    IM_ASSERT(context->frame_started);
}

C3ImGuiContext* c3_imgui_create_context(SDL_Window* window, SDL_Renderer* renderer)
{
    if (!window || !renderer)
    {
        SDL_SetError("ImGui requires a window and renderer");
        return nullptr;
    }
    if (SDL_GetRenderer(window) != renderer)
    {
        SDL_SetError("ImGui renderer must belong to the supplied window");
        return nullptr;
    }

    auto* context = static_cast<C3ImGuiContext*>(SDL_calloc(1, sizeof(C3ImGuiContext)));
    if (!context)
    {
        SDL_OutOfMemory();
        return nullptr;
    }

    IMGUI_CHECKVERSION();
    ImGuiContext* previous = ImGui::GetCurrentContext();
    context->imgui = ImGui::CreateContext();
    context->renderer = renderer;
    select_context(context);
    ImGui::GetIO().ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard;
    ImGui::StyleColorsDark();

    if (!ImGui_ImplSDL3_InitForSDLRenderer(window, renderer))
    {
        ImGui::DestroyContext(context->imgui);
        ImGui::SetCurrentContext(previous);
        SDL_free(context);
        SDL_SetError("Could not initialize the ImGui SDL3 platform backend");
        return nullptr;
    }
    if (!ImGui_ImplSDLRenderer3_Init(renderer))
    {
        ImGui_ImplSDL3_Shutdown();
        ImGui::DestroyContext(context->imgui);
        ImGui::SetCurrentContext(previous);
        SDL_free(context);
        SDL_SetError("Could not initialize the ImGui SDLRenderer3 backend");
        return nullptr;
    }
    return context;
}

void c3_imgui_destroy_context(C3ImGuiContext* context)
{
    if (!context)
        return;

    ImGuiContext* previous = ImGui::GetCurrentContext();
    select_context(context);
    if (context->frame_started)
        ImGui::EndFrame();
    ImGui_ImplSDLRenderer3_Shutdown();
    ImGui_ImplSDL3_Shutdown();
    ImGui::DestroyContext(context->imgui);
    ImGui::SetCurrentContext(previous == context->imgui ? nullptr : previous);
    SDL_free(context);
}

bool c3_imgui_process_event(C3ImGuiContext* context, const SDL_Event* event)
{
    select_context(context);
    IM_ASSERT(event != nullptr);
    return ImGui_ImplSDL3_ProcessEvent(event);
}

bool c3_imgui_new_frame(C3ImGuiContext* context)
{
    select_context(context);
    if (context->frame_started)
        return SDL_SetError("ImGui newFrame called before rendering the previous frame");
    ImGui_ImplSDLRenderer3_NewFrame();
    ImGui_ImplSDL3_NewFrame();
    ImGui::NewFrame();
    context->frame_started = true;
    return true;
}

bool c3_imgui_render(C3ImGuiContext* context)
{
    select_context(context);
    if (!context->frame_started)
        return SDL_SetError("ImGui render called without newFrame");
    ImGui::Render();
    ImGui_ImplSDLRenderer3_RenderDrawData(ImGui::GetDrawData(), context->renderer);
    context->frame_started = false;
    return true;
}

void c3_imgui_disable_ini_file(C3ImGuiContext* context)
{
    select_context(context);
    IM_ASSERT(!context->frame_started);
    ImGui::GetIO().IniFilename = nullptr;
}

void c3_imgui_enable_docking(C3ImGuiContext* context, bool enabled)
{
    select_context(context);
    IM_ASSERT(!context->frame_started);
    if (enabled)
        ImGui::GetIO().ConfigFlags |= ImGuiConfigFlags_DockingEnable;
    else
        ImGui::GetIO().ConfigFlags &= ~ImGuiConfigFlags_DockingEnable;
}

uint32_t c3_imgui_dock_space_over_viewport(C3ImGuiContext* context, uint32_t id, uint32_t flags)
{
    select_frame(context);
    IM_ASSERT(ImGui::GetIO().ConfigFlags & ImGuiConfigFlags_DockingEnable);
    return ImGui::DockSpaceOverViewport(id, ImGui::GetMainViewport(), static_cast<ImGuiDockNodeFlags>(flags));
}

void c3_imgui_next_window_dock_id(C3ImGuiContext* context, uint32_t id, int condition)
{
    select_frame(context);
    IM_ASSERT(ImGui::GetIO().ConfigFlags & ImGuiConfigFlags_DockingEnable);
    ImGui::SetNextWindowDockID(id, static_cast<ImGuiCond>(condition));
}

uint32_t c3_imgui_window_dock_id(C3ImGuiContext* context)
{
    select_frame(context);
    return ImGui::GetWindowDockID();
}

bool c3_imgui_window_docked(C3ImGuiContext* context)
{
    select_frame(context);
    return ImGui::IsWindowDocked();
}

bool c3_imgui_wants_mouse(C3ImGuiContext* context)
{
    select_context(context);
    return ImGui::GetIO().WantCaptureMouse;
}

bool c3_imgui_wants_keyboard(C3ImGuiContext* context)
{
    select_context(context);
    return ImGui::GetIO().WantCaptureKeyboard;
}

bool c3_imgui_wants_text_input(C3ImGuiContext* context)
{
    select_context(context);
    return ImGui::GetIO().WantTextInput;
}

void c3_imgui_show_demo_window(C3ImGuiContext* context, bool* open)
{
    select_frame(context);
    ImGui::ShowDemoWindow(open);
}

void c3_imgui_set_next_window_size(C3ImGuiContext* context, float width, float height)
{
    select_frame(context);
    ImGui::SetNextWindowSize(ImVec2(width, height), ImGuiCond_FirstUseEver);
}

bool c3_imgui_begin(C3ImGuiContext* context, const char* name, bool* open, uint32_t flags)
{
    select_frame(context);
    return ImGui::Begin(name, open, static_cast<ImGuiWindowFlags>(flags));
}

bool c3_imgui_begin_mainmenu_bar(C3ImGuiContext* context)
{
    select_frame(context);
    return ImGui::BeginMainMenuBar();
}

void c3_imgui_end_mainmenu_bar(C3ImGuiContext* context)
{
    select_frame(context);
    ImGui::EndMainMenuBar();
}

bool c3_imgui_menu_item(C3ImGuiContext* context, const char* label, const char* shortcut, bool* p_selected, bool enabled)
{
    select_frame(context);
    return ImGui::MenuItem(label, shortcut, p_selected, enabled);
}

bool c3_imgui_begin_menu(C3ImGuiContext* context, const char* label, bool enabled)
{
    select_frame(context);
    return ImGui::BeginMenu(label, enabled);
}

void c3_imgui_end_menu(C3ImGuiContext* context)
{
    select_frame(context);
    ImGui::EndMenu();
}


void c3_imgui_end(C3ImGuiContext* context)
{
    select_frame(context);
    ImGui::End();
}

void c3_imgui_text(C3ImGuiContext* context, const char* text, size_t length)
{
    select_frame(context);
    IM_ASSERT(text != nullptr || length == 0);
    const char* start = length == 0 ? "" : text;
    ImGui::TextUnformatted(start, start + length);
}

bool c3_imgui_button(C3ImGuiContext* context, const char* label, float width, float height)
{
    select_frame(context);
    return ImGui::Button(label, ImVec2(width, height));
}

bool c3_imgui_checkbox(C3ImGuiContext* context, const char* label, bool* value)
{
    select_frame(context);
    return ImGui::Checkbox(label, value);
}

bool c3_imgui_slider_int(C3ImGuiContext* context, const char* label, int* value, int min, int max)
{
    select_frame(context);
    return ImGui::SliderInt(label, value, min, max);
}

bool c3_imgui_slider_float(C3ImGuiContext* context, const char* label, float* value, float min, float max)
{
    select_frame(context);
    return ImGui::SliderFloat(label, value, min, max);
}

bool c3_imgui_input_text(C3ImGuiContext* context, const char* label, char* buffer, size_t capacity)
{
    select_frame(context);
    IM_ASSERT(buffer != nullptr && capacity > 0);
    return ImGui::InputText(label, buffer, capacity);
}

void c3_imgui_separator(C3ImGuiContext* context)
{
    select_frame(context);
    ImGui::Separator();
}

void c3_imgui_same_line(C3ImGuiContext* context, float offset, float spacing)
{
    select_frame(context);
    ImGui::SameLine(offset, spacing);
}

void c3_imgui_image(C3ImGuiContext* context, SDL_Texture* texture, float width, float height)
{
    select_frame(context);
    IM_ASSERT(texture != nullptr);
    ImGui::Image(static_cast<ImTextureID>(reinterpret_cast<uintptr_t>(texture)), ImVec2(width, height));
}

static C3ImGuiVec2 vec2(ImVec2 value) { return {value.x, value.y}; }

void c3_imgui_get_io(C3ImGuiContext* context, C3ImGuiIO* out)
{
    select_context(context);
    const ImGuiIO& io = ImGui::GetIO();
    *out = {vec2(io.DisplaySize), vec2(io.DisplayFramebufferScale), vec2(io.MousePos),
        io.DeltaTime, io.Framerate, io.WantCaptureMouse, io.WantCaptureKeyboard, io.WantTextInput};
}

void c3_imgui_get_layout(C3ImGuiContext* context, C3ImGuiLayout* out)
{
    select_frame(context);
    *out = {vec2(ImGui::GetCursorScreenPos()), vec2(ImGui::GetWindowPos()),
        vec2(ImGui::GetWindowSize()), vec2(ImGui::GetContentRegionAvail()), vec2(ImGui::GetIO().MousePos)};
}

void c3_imgui_get_style_metrics(C3ImGuiContext* context, C3ImGuiStyleMetrics* out)
{
    select_frame(context);
    const ImGuiStyle& s = ImGui::GetStyle();
    *out = {ImGui::GetTextLineHeight(), ImGui::GetFrameHeightWithSpacing(),
        ImGui::GetTextLineHeightWithSpacing(), s.ScrollbarSize, s.WindowPadding.x,
        s.FramePadding.x, s.ItemSpacing.y, s.ItemInnerSpacing.x,
        ImGui::GetColorU32(ImGuiCol_Text), ImGui::GetColorU32(ImGuiCol_TextDisabled),
        ImGui::GetColorU32(ImGuiCol_Border), ImGui::GetColorU32(ImGuiCol_FrameBg),
        ImGui::GetColorU32(ImGuiCol_TextSelectedBg)};
}

float c3_imgui_calc_text_width(C3ImGuiContext* context, const char* text)
{ select_frame(context); return ImGui::CalcTextSize(text).x; }
void c3_imgui_window_constraints(C3ImGuiContext* context, float x1, float y1, float x2, float y2)
{ select_frame(context); ImGui::SetNextWindowSizeConstraints(ImVec2(x1, y1), ImVec2(x2, y2)); }
void c3_imgui_window_size(C3ImGuiContext* context, float width, float height)
{ select_frame(context); ImGui::SetWindowSize(ImVec2(width, height)); }
bool c3_imgui_begin_child(C3ImGuiContext* context, const char* id, float width, float height, uint32_t flags)
{ select_frame(context); return ImGui::BeginChild(id, ImVec2(width, height), ImGuiChildFlags_None, static_cast<ImGuiWindowFlags>(flags)); }
void c3_imgui_end_child(C3ImGuiContext* context)
{ select_frame(context); ImGui::EndChild(); }
void c3_imgui_scroll_y(C3ImGuiContext* context, float y)
{ select_frame(context); ImGui::SetScrollY(y); }
void c3_imgui_push_style_var2(C3ImGuiContext* context, int var, float x, float y)
{
    select_frame(context);
    IM_ASSERT(var == 0 || var == 1);
    ImGui::PushStyleVar(var == 0 ? ImGuiStyleVar_FramePadding : ImGuiStyleVar_ItemSpacing, ImVec2(x, y));
}
void c3_imgui_pop_style_var(C3ImGuiContext* context, int count)
{ select_frame(context); ImGui::PopStyleVar(count); }
void c3_imgui_cursor_x(C3ImGuiContext* context, float x)
{ select_frame(context); ImGui::SetCursorPosX(x); }
void c3_imgui_cursor_y(C3ImGuiContext* context, float y)
{ select_frame(context); ImGui::SetCursorPosY(y); }
void c3_imgui_cursor_screen(C3ImGuiContext* context, float x, float y)
{ select_frame(context); ImGui::SetCursorScreenPos(ImVec2(x, y)); }
void c3_imgui_dummy(C3ImGuiContext* context, float width, float height)
{ select_frame(context); ImGui::Dummy(ImVec2(width, height)); }
void c3_imgui_push_id(C3ImGuiContext* context, size_t id)
{ select_frame(context); ImGui::PushID(reinterpret_cast<void*>(id)); }
void c3_imgui_pop_id(C3ImGuiContext* context)
{ select_frame(context); ImGui::PopID(); }
void c3_imgui_keyboard_focus(C3ImGuiContext* context)
{ select_frame(context); ImGui::SetKeyboardFocusHere(); }
void c3_imgui_item_width(C3ImGuiContext* context, float width)
{ select_frame(context); ImGui::SetNextItemWidth(width); }
bool c3_imgui_item_hovered(C3ImGuiContext* context)
{ select_frame(context); return ImGui::IsItemHovered(); }
bool c3_imgui_item_active(C3ImGuiContext* context)
{ select_frame(context); return ImGui::IsItemActive(); }
bool c3_imgui_mouse_clicked(C3ImGuiContext* context, int button)
{ select_frame(context); return ImGui::IsMouseClicked(button); }
bool c3_imgui_mouse_released(C3ImGuiContext* context, int button)
{ select_frame(context); return ImGui::IsMouseReleased(button); }
bool c3_imgui_mouse_rect(C3ImGuiContext* context, float x1, float y1, float x2, float y2)
{ select_frame(context); return ImGui::IsMouseHoveringRect(ImVec2(x1, y1), ImVec2(x2, y2)); }
bool c3_imgui_window_hovered(C3ImGuiContext* context, bool children)
{ select_frame(context); return ImGui::IsWindowHovered(children ? ImGuiHoveredFlags_ChildWindows : ImGuiHoveredFlags_None); }
bool c3_imgui_key_pressed(C3ImGuiContext* context, int key)
{ select_frame(context); return ImGui::IsKeyPressed(static_cast<ImGuiKey>(key)); }
bool c3_imgui_invisible_button(C3ImGuiContext* context, const char* id, float width, float height)
{ select_frame(context); return ImGui::InvisibleButton(id, ImVec2(width, height)); }
bool c3_imgui_open_popup(C3ImGuiContext* context, const char* id)
{ select_frame(context); return ImGui::OpenPopup(id); }
bool c3_imgui_begin_popup(C3ImGuiContext* context, const char* id)
{ select_frame(context); return ImGui::BeginPopup(id); }
void c3_imgui_end_popup(C3ImGuiContext* context)
{ select_frame(context); ImGui::EndPopup(); }
bool c3_imgui_drag_int(C3ImGuiContext* context, const char* label, int* value, float speed, int min, int max, const char* format)
{ select_frame(context); return ImGui::DragInt(label, value, speed, min, max, format, ImGuiSliderFlags_AlwaysClamp); }
bool c3_imgui_begin_combo(C3ImGuiContext* context, const char* label, const char* preview)
{ select_frame(context); return ImGui::BeginCombo(label, preview, ImGuiComboFlags_HeightLargest); }
void c3_imgui_end_combo(C3ImGuiContext* context)
{ select_frame(context); ImGui::EndCombo(); }
bool c3_imgui_selectable(C3ImGuiContext* context, const char* label, bool selected)
{ select_frame(context); return ImGui::Selectable(label, selected); }
void c3_imgui_align_text(C3ImGuiContext* context)
{ select_frame(context); ImGui::AlignTextToFramePadding(); }
void c3_imgui_draw_line(C3ImGuiContext* context, float x1, float y1, float x2, float y2, uint32_t color)
{ select_frame(context); ImGui::GetWindowDrawList()->AddLine(ImVec2(x1, y1), ImVec2(x2, y2), color); }
void c3_imgui_draw_rect(C3ImGuiContext* context, float x1, float y1, float x2, float y2, uint32_t color)
{ select_frame(context); ImGui::GetWindowDrawList()->AddRectFilled(ImVec2(x1, y1), ImVec2(x2, y2), color); }
void c3_imgui_draw_text(C3ImGuiContext* context, float x, float y, uint32_t color, const char* text, size_t length)
{
    select_frame(context);
    const char* start = length == 0 ? "" : text;
    ImGui::GetWindowDrawList()->AddText(ImVec2(x, y), color, start, start + length);
}
void c3_imgui_text_colored(C3ImGuiContext* context, uint32_t color, const char* text, size_t length)
{
    select_frame(context);
    ImGui::PushStyleColor(ImGuiCol_Text, color);
    c3_imgui_text(context, text, length);
    ImGui::PopStyleColor();
}
void c3_imgui_clip_rows(C3ImGuiContext* context, int count, float height, int include_row, C3ImGuiRowCallback callback, void* user)
{
    select_frame(context);
    IM_ASSERT(callback != nullptr);
    ImGuiListClipper clipper;
    clipper.Begin(count, height);
    if (include_row >= 0 && include_row < count)
        clipper.IncludeItemByIndex(include_row);
    while (clipper.Step())
        callback(clipper.DisplayStart, clipper.DisplayEnd, user);
}

struct InputCallbackAdapter { C3ImGuiInputCallback callback; void* user; };
static int input_callback(ImGuiInputTextCallbackData* data)
{
    auto* adapter = static_cast<InputCallbackAdapter*>(data->UserData);
    return adapter->callback(data, adapter->user);
}
bool c3_imgui_input_text_ex(C3ImGuiContext* context, const char* label, char* buffer, size_t capacity,
    uint32_t flags, C3ImGuiInputCallback callback, void* user)
{
    select_frame(context);
    IM_ASSERT(buffer != nullptr && capacity > 0);
    InputCallbackAdapter adapter = {callback, user};
    return ImGui::InputText(label, buffer, capacity, static_cast<ImGuiInputTextFlags>(flags),
        callback ? input_callback : nullptr, &adapter);
}
void c3_imgui_input_state(void* opaque, C3ImGuiInputState* out)
{
    auto* data = static_cast<ImGuiInputTextCallbackData*>(opaque);
    *out = {data->CursorPos, data->SelectionStart, data->SelectionEnd, data->BufTextLen};
}
void c3_imgui_input_replace(void* opaque, const char* text)
{
    auto* data = static_cast<ImGuiInputTextCallbackData*>(opaque);
    data->DeleteChars(0, data->BufTextLen);
    data->InsertChars(0, text);
}

void c3_imgui_push_style_color(C3ImGuiContext* context, int index, uint32_t color)
{
    select_frame(context);
    ImGui::PushStyleColor(static_cast<ImGuiCol>(index), color);
}
void c3_imgui_pop_style_color(C3ImGuiContext* context, int count)
{
    select_frame(context);
    ImGui::PopStyleColor(count);
}

void c3_imgui_input_selection(void* opaque, int start, int end, int cursor)
{
    auto* data = static_cast<ImGuiInputTextCallbackData*>(opaque);
    data->SelectionStart = start;
    data->SelectionEnd = end;
    data->CursorPos = cursor;
}

void c3_imgui_indent(C3ImGuiContext* context, float indent_w)
{
    select_frame(context);
    ImGui::Indent(indent_w);
}
void c3_imgui_unindent(C3ImGuiContext* context, float indent_w)
{
    select_frame(context);
    ImGui::Unindent(indent_w);
}
bool c3_imgui_collapsing_header(C3ImGuiContext* context, const char* label, int flags)
{
    select_frame(context);
    return ImGui::CollapsingHeader(label, static_cast<ImGuiTreeNodeFlags>(flags));
}
bool c3_imgui_input_text_multiline(C3ImGuiContext* context, const char* label, char* buffer, size_t capacity,
                                   float width, float height, uint32_t flags, C3ImGuiInputCallback callback, void* user)
{
    select_frame(context);
    IM_ASSERT(buffer != nullptr && capacity > 0);
    InputCallbackAdapter adapter = {callback, user};
    return ImGui::InputTextMultiline(label, buffer, capacity, ImVec2(width, height),
        static_cast<ImGuiInputTextFlags>(flags), callback ? input_callback : nullptr, &adapter);
}
void c3_imgui_get_content_region_avail(C3ImGuiContext* context, float* width, float* height)
{
    select_frame(context);
    ImVec2 avail = ImGui::GetContentRegionAvail();
    *width = avail.x;
    *height = avail.y;
}

int c3_imgui_get_cursor_pos_x(C3ImGuiContext* context)
{
    select_frame(context);
    return ImGui::GetCursorPosX();
}
int c3_imgui_get_cursor_pos_y(C3ImGuiContext* context)
{
    select_frame(context);
    return ImGui::GetCursorPosY();
}