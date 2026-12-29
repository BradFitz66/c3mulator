/*
 * C3 port of Dear ImGui Club's MemoryEditor v0.59:
 * https://github.com/ocornut/imgui_club/blob/main/imgui_memory_editor/imgui_memory_editor.h
 * Modified extensively for gameboy debugging purposes (e.g., added breakpoints, memory area breaks)
 * Won't work the same as the original version.
 * The MIT License (MIT)
 * Copyright (c) 2017-2024 Omar Cornut
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */
module emulator::imgui::memory_editor;
import emulator::memory;
import std::io;

import imgui;
import libc;

const usz INVALID_ADDR = (usz)-1;

enum DataFormat { BIN, DEC, HEX }
enum DataType { INT8, UINT8, INT16, UINT16, INT32, UINT32, INT64, UINT64, FLOAT, DOUBLE }
enum Endianness { LITTLE, BIG }

alias ReadFn = fn char(char* memory, usz offset, void* user_data);
alias WriteFn = fn void(char* memory, usz offset, char value, void* user_data);
alias HighlightFn = fn bool(char* memory, usz offset, void* user_data);
alias BgColorFn = fn uint(char* memory, usz offset, void* user_data);

struct Breakpoint
{
	usz address;
	bool enabled;
}

const usz MEMORY_AREA_ROM0             = 0x0000;
const usz MEMORY_AREA_ROMX             = 0x4000;
const usz MEMORY_AREA_VRAM             = 0x8000;
const usz MEMORY_AREA_EXTERNAL_RAM     = 0xA000;
const usz MEMORY_AREA_WORK_RAM         = 0xC000;
const usz MEMORY_AREA_ECHO_RAM         = 0xE000;
const usz MEMORY_AREA_OAM              = 0xFE00;
const usz MEMORY_AREA_UNUSED           = 0xFEA0;
const usz MEMORY_AREA_IO               = 0xFF00;
const usz MEMORY_AREA_HIGH_RAM         = 0xFF80;
const usz MEMORY_AREA_INTERRUPT_ENABLE = 0xFFFF;


struct MemoryEditor
{
	bool open, read_only;
	int cols;
	bool opt_show_options, opt_show_data_preview, opt_show_hex_ii, opt_show_ascii;
	bool opt_grey_out_zeroes, opt_upper_case_hex, opt_visualize_memory_areas;
	int opt_mid_cols_count, opt_addr_digits_count;
	float opt_footer_extra_height;
	uint highlight_color;
	ReadFn read_fn;
	WriteFn write_fn;
	HighlightFn highlight_fn;
	BgColorFn bg_color_fn;
	void* user_data;

	bool mouse_hovered;
	usz mouse_hovered_addr;
	String error;

	bool contents_width_changed;
	usz data_preview_addr, data_editing_addr;
	bool data_editing_take_focus;
	char[32] data_input_buf, addr_input_buf;
	usz goto_addr, highlight_min, highlight_max;
	Endianness preview_endianness;
	DataType preview_data_type;

	Breakpoint* breakpoints;
	sz breakpoints_count;

}

struct Sizes
{
	int addr_digits;
	float line_height, glyph_width, hex_cell_width, mid_spacing;
	float hex_min_x, hex_max_x, ascii_min_x, ascii_max_x, window_width;
}

struct DrawState
{
	MemoryEditor* editor;
	imgui::Context* ui;
	char* memory;
	usz size, base;
	Sizes sizes;
	imgui::StyleMetrics style;
	usz preview_size, editing_next;
	bool data_next;
}

struct ByteInputState
{
	char[3] overwrite;
	int cursor;
}

bitstruct InitFlags :  int 
{ 
	bool show_options      : 0;
	bool show_ascii        : 1;
	bool show_hex_ii       : 2;
	bool show_data_preview : 3;
	bool grey_out_zeroes    : 4;
	bool upper_case_hex     : 5;
	bool visualize_memory_areas : 6;
}

fn MemoryEditor* MemoryEditor.init(MemoryEditor* self, InitFlags flags)
{
	*self = {
		.open = true, .cols = 16,
		.opt_show_options = (flags.show_options),
		.opt_show_ascii = (flags.show_ascii),
		.opt_grey_out_zeroes = (flags.grey_out_zeroes), .opt_upper_case_hex = (flags.upper_case_hex), .opt_mid_cols_count = 8,
		.opt_show_hex_ii = (flags.show_hex_ii),
		.opt_show_data_preview = (flags.show_data_preview),
		.highlight_color = 0x32ffffff,
		.data_preview_addr = INVALID_ADDR, .data_editing_addr = INVALID_ADDR,
		.goto_addr = INVALID_ADDR, .highlight_min = INVALID_ADDR, .highlight_max = INVALID_ADDR,
		.preview_data_type = INT32
	};
	return self;
}

fn void MemoryEditor.goto_addr_and_highlight(MemoryEditor* self, usz first, usz end)
{
	assert(first <= end, "Highlight ranges are half-open [first, end)");
	self.goto_addr = first;
	self.highlight_min = first;
	self.highlight_max = end;
}

fn usz DataType.byte_size(DataType type)
{
	const usz[10] SIZES = {1, 1, 2, 2, 4, 4, 8, 8, 4, 8};
	return SIZES[(int)type];
}

fn ZString DataType.label(DataType type)
{
	const ZString[10] NAMES = {"Int8", "Uint8", "Int16", "Uint16", "Int32", "Uint32",
		"Int64", "Uint64", "Float", "Double"};
	return NAMES[(int)type];
}

fn char MemoryEditor.read_byte(MemoryEditor* self, char* memory, usz offset)
{
	return self.read_fn ? self.read_fn(memory, offset, self.user_data) : memory[offset];
}

fn bool MemoryEditor.commit_edit(MemoryEditor* self, char* memory, usz size, usz offset, String input)
{
	if (self.read_only) {
		self.error = "Memory is read-only";
		return false;
	}
	if (offset >= size) {
		self.error = "Address is outside the memory range";
		return false;
	}
	if (try value = input.to_ulong(16)) {
		if (value <= 255) {
			if (self.write_fn) {
				self.write_fn(memory, offset, (char)value, self.user_data);
			}
			else {
				assert(memory != null, "Callback-backed memory requires a write_fn");
				memory[offset] = (char)value;
			}
			self.error = "";
			return true;
		}
	}
	self.error = "Enter a hexadecimal byte from 00 to FF";
	return false;
}

fn String MemoryEditor.draw_preview_data(MemoryEditor* self, usz addr, char* memory,
	usz size, DataType type, DataFormat format, char[] output)
{
	assert(output.len >= 128, "Preview output needs at least 128 bytes");
	if (addr >= size) {
		char[4] unavailable = "N/A";
		output[:4] = unavailable[..];
		return (String)output[:3];
	}
	assert(memory != null || self.read_fn != null);
	usz count = min(type.byte_size(), size - addr);
	ulong bits;
	for (usz i = 0; i < count; i++) {
		usz shift = self.preview_endianness == LITTLE ? i * 8 : (count - i - 1) * 8;
		bits |= (ulong)self.read_byte(memory, addr + i) << shift;
	}
	if (format == BIN) {
		usz out;
		for (int byte_index = (int)count - 1; byte_index >= 0; byte_index--) {
			for (int bit = 7; bit >= 0; bit--) {
				output[out++] = (bits & ((ulong)1 << (byte_index * 8 + bit))) != 0 ? '1' : '0';
			}
			output[out++] = ' ';
		}
		output[out] = 0;
		return (String)output[:out];
	}
	int result;
	if (type == FLOAT || type == DOUBLE) {
		double value = type == FLOAT ? (double)bitcast((uint)bits, float) : bitcast(bits, double);
		result = libc::snprintf(output.ptr, output.len, format == HEX ? "%a" : "%f", value);
	}
	else if (format == HEX) {
		result = libc::snprintf(output.ptr, output.len, "0x%0*llx", (int)type.byte_size() * 2, bits);
	}
	else {
		switch (type) {
			case INT8: result = libc::snprintf(output.ptr, output.len, "%lld", (long)(ichar)bits);
			case INT16: result = libc::snprintf(output.ptr, output.len, "%lld", (long)(short)bits);
			case INT32: result = libc::snprintf(output.ptr, output.len, "%lld", (long)(int)bits);
			case INT64: result = libc::snprintf(output.ptr, output.len, "%lld", (long)bits);
			default: result = libc::snprintf(output.ptr, output.len, "%llu", bits);
		}
	}
	assert(result >= 0, "Could not format the memory preview");
	return ((ZString)output.ptr).str_view();
}

fn Sizes MemoryEditor.calc_sizes(MemoryEditor* self, imgui::Context* ui, usz size, usz base)
{
	if (self.cols < 1) self.cols = 1;
	assert(size == 0 || base <= INVALID_ADDR - (size - 1), "Displayed address range overflows");
	assert(self.opt_addr_digits_count >= 0 && self.opt_addr_digits_count <= 16);
	Sizes s;
	s.addr_digits = self.opt_addr_digits_count;
	if (s.addr_digits == 0) {
		s.addr_digits = 1;
		for (usz n = size == 0 ? base : base + size - 1; n >= 16; n >>= 4) s.addr_digits++;
	}
	imgui::StyleMetrics style;
	imgui::getStyleMetrics(ui, &style);
	s.line_height = style.line_height;
	s.glyph_width = imgui::calcTextWidth(ui, "F") + 1;
	s.hex_cell_width = (float)(int)(s.glyph_width * 2.5);
	s.mid_spacing = (float)(int)(s.hex_cell_width * 0.25);
	s.hex_min_x = (float)(s.addr_digits + 2) * s.glyph_width;
	s.hex_max_x = s.hex_min_x + s.hex_cell_width * (float)self.cols;
	s.ascii_min_x = s.ascii_max_x = s.hex_max_x;
	if (self.opt_show_ascii) {
		s.ascii_min_x += s.glyph_width;
		if (self.opt_mid_cols_count > 0) {
			s.ascii_min_x += (float)(1 + (self.cols - 1) / self.opt_mid_cols_count) * s.mid_spacing;
		}
		s.ascii_max_x = s.ascii_min_x + (float)self.cols * s.glyph_width;
	}
	else if (self.opt_mid_cols_count > 0) {
		s.ascii_max_x += (float)((self.cols - 1) / self.opt_mid_cols_count) * s.mid_spacing;
	}
	s.window_width = s.ascii_max_x + style.scrollbar_size + style.window_padding_x * 2 + s.glyph_width;
	return s;
}

fn void MemoryEditor.draw_window(MemoryEditor* self, imgui::Context* ui, ZString title,
	char* memory, usz size, usz base = 0)
{
	if (!self.open) return;
	Sizes s = self.calc_sizes(ui, size, base);
	imgui::setNextWindowSize(ui, s.window_width, s.window_width * 0.6);
	imgui::setNextWindowSizeConstraints(ui, 0, 0, s.window_width, 3.402823466e38);
	if (imgui::begin(ui, title, &self.open, {.no_scrollbar = true})) {
		self.draw_contents(ui, memory, size, base);
		if (self.contents_width_changed) {
			s = self.calc_sizes(ui, size, base);
			imgui::Layout layout;
			imgui::getLayout(ui, &layout);
			imgui::setWindowSize(ui, s.window_width, layout.window_size.y);
		}
	}
	imgui::end(ui);
}

fn bool DrawState.highlighted(DrawState* state, usz addr)
{
	MemoryEditor* self = state.editor;
	return (addr >= self.highlight_min && addr < self.highlight_max) ||
		(self.highlight_fn && self.highlight_fn(state.memory, addr, self.user_data)) ||
		(self.data_preview_addr != INVALID_ADDR && addr >= self.data_preview_addr &&
			addr - self.data_preview_addr < state.preview_size);
}

fn int byte_input_callback(imgui::InputTextCallbackData* data, void* user_data) @private
{
	ByteInputState* input = (ByteInputState*)user_data;
	imgui::InputTextState state;
	imgui::getInputTextState(data, &state);
	if (state.selection_start == state.selection_end) input.cursor = state.cursor;
	if (state.selection_start == 0 && state.selection_end == state.text_length) {
		imgui::replaceInputText(data, (ZString)&input.overwrite);
		imgui::setInputTextSelection(data, 0, 2, 0);
	}
	return 0;
}

fn void draw_rows(int start, int end, void* user_data) @private
{
	DrawState* state = (DrawState*)user_data;
	MemoryEditor* self = state.editor;
	imgui::Context* ui = state.ui;
	Sizes s = state.sizes;
	uint disabled = self.opt_grey_out_zeroes ? state.style.text_disabled : state.style.text;
	ZString address_format = self.opt_upper_case_hex ? "%0*llX: " : "%0*llx: ";
	ZString data_format = self.opt_upper_case_hex ? "%0*llX" : "%0*llx";
	ZString byte_format = self.opt_upper_case_hex ? "%02X" : "%02x";
	for (int line = start; line < end; line++) {
		usz row = (usz)line * (usz)self.cols;
		char[40] address_buf;
		switch(row) {
			case MEMORY_AREA_ROM0            :  imgui::text(ui, "ROM0"            ); imgui::separator(state.ui); break;
			case MEMORY_AREA_ROMX            :  imgui::text(ui, "ROMX"            ); imgui::separator(state.ui); break;
			case MEMORY_AREA_VRAM            :  imgui::text(ui, "VRAM"            ); imgui::separator(state.ui); break;
			case MEMORY_AREA_EXTERNAL_RAM    :  imgui::text(ui, "External RAM"    ); imgui::separator(state.ui); break;
			case MEMORY_AREA_WORK_RAM        :  imgui::text(ui, "Work RAM"        ); imgui::separator(state.ui); break;
			case MEMORY_AREA_ECHO_RAM        :  imgui::text(ui, "Echo RAM"        ); imgui::separator(state.ui); break;
			case MEMORY_AREA_OAM             :  imgui::text(ui, "OAM"             ); imgui::separator(state.ui); break;
			case MEMORY_AREA_UNUSED          :  imgui::text(ui, "Unused"          ); imgui::separator(state.ui); break;
			case MEMORY_AREA_IO              :  imgui::text(ui, "IO"              ); imgui::separator(state.ui); break;
			case MEMORY_AREA_HIGH_RAM        :  imgui::text(ui, "High RAM"        ); imgui::separator(state.ui); break;
			case MEMORY_AREA_INTERRUPT_ENABLE:  imgui::text(ui, "Interrupt Enable"); imgui::separator(state.ui); break;
		}

		libc::snprintf(&address_buf, address_buf.len, address_format, s.addr_digits, (ulong)(state.base + row));
		imgui::text(ui, ((ZString)&address_buf).str_view());
		usz row_count = min((usz)self.cols, state.size - row);
		for (usz n = 0; n < row_count; n++) {
			usz addr = row + n;
			float x = s.hex_min_x + s.hex_cell_width * (float)n;
			if (self.opt_mid_cols_count > 0) x += (float)(n / (usz)self.opt_mid_cols_count) * s.mid_spacing;
			imgui::sameLine(ui, x);
			uint background;
			bool next_highlighted;
			if (state.highlighted(addr)) {
				background = self.highlight_color;
				next_highlighted = addr + 1 < state.size && state.highlighted(addr + 1);
			}
			else if (self.bg_color_fn) {
				background = self.bg_color_fn(state.memory, addr, self.user_data);
				next_highlighted = addr + 1 < state.size &&
					(self.bg_color_fn(state.memory, addr + 1, self.user_data) & 0xff000000) != 0;
			}
			if (background != 0) {
				float width = s.glyph_width * 2;
				if (next_highlighted || n + 1 == (usz)self.cols) {
					width = s.hex_cell_width;
					if (self.opt_mid_cols_count > 0 && n + 1 < (usz)self.cols &&
						(n + 1) % (usz)self.opt_mid_cols_count == 0) width += s.mid_spacing;
				}
				imgui::Layout pos;
				imgui::getLayout(ui, &pos);
				imgui::drawRectFilled(ui, pos.cursor.x, pos.cursor.y, pos.cursor.x + width, pos.cursor.y + s.line_height, background);
			}
			
			char value = self.read_byte(state.memory, addr);
			if (self.data_editing_addr == addr) {
				imgui::pushId(ui, addr);
				if (self.data_editing_take_focus) {
					imgui::setKeyboardFocusHere(ui);
					libc::snprintf(&self.addr_input_buf, self.addr_input_buf.len, data_format, s.addr_digits, (ulong)(state.base + addr));
					libc::snprintf(&self.data_input_buf, self.data_input_buf.len, byte_format, (uint)value);
				}
				ByteInputState input = {.cursor = -1};
				libc::snprintf(&input.overwrite, input.overwrite.len, byte_format, (uint)value);
				imgui::InputTextFlags flags = {
					.chars_hexadecimal = true, .enter_returns_true = true, .auto_select_all = true,
					.no_horizontal_scroll = true, .callback_always = true, .always_overwrite = true,
					.read_only = self.read_only
				};
				imgui::setNextItemWidth(ui, s.glyph_width * 2);
				bool has_breakpoint = false;
				imgui::Layout pos;
				imgui::getLayout(ui, &pos);
				for (usz i = 0; i < (usz)state.editor.breakpoints_count; i++) {
					if (state.editor.breakpoints[i].address == (usz)addr) {
						has_breakpoint = true;
						break;
					}
				}
				if (has_breakpoint) {
					imgui::drawRectFilled(ui, pos.cursor.x, pos.cursor.y, pos.cursor.x + s.glyph_width*2, pos.cursor.y + s.line_height, 0xff0000aa);
				}

				bool write = imgui::inputTextEx(ui, "##data", &self.data_input_buf,self.data_input_buf.len, flags, &byte_input_callback, &input);

				//Disable to stop the editor losing focus when clicking outside of it (so breakpoints can be added)

				// if (!write && !self.data_editing_take_focus && !imgui::isItemActive(ui)) {
				// 	self.data_editing_addr = state.editing_next = INVALID_ADDR;
				// }
				self.data_editing_take_focus = false;
				write = write || input.cursor >= 2;
				if (state.editing_next != INVALID_ADDR) write = false;
				if (write && !self.read_only) {
					state.data_next = self.commit_edit(state.memory, state.size, addr, ((ZString)&self.data_input_buf).str_view());
				}
				imgui::popId(ui);
			}
			else {
				char[4] buffer;
				uint color = state.style.text;
				if (self.opt_show_hex_ii && value >= 32 && value < 128) {
					buffer = {'.', value, ' ', 0};
				}
				else if (self.opt_show_hex_ii && value == 0) {
					buffer = {' ', ' ', ' ', 0};
				}
				else if (self.opt_show_hex_ii && value == 255 && self.opt_grey_out_zeroes) {
					buffer = {'#', '#', ' ', 0};
					color = disabled;
				}
				else {
					libc::snprintf(&buffer, buffer.len, byte_format, (uint)value);
					buffer[2] = ' ';
					if (value == 0) color = disabled;
				}

				imgui::Layout pos;
				imgui::getLayout(ui, &pos);


				bool has_breakpoint = false;
				for (usz i = 0; i < (usz)state.editor.breakpoints_count; i++) {
					if (state.editor.breakpoints[i].address == (usz)addr) {
						has_breakpoint = true;
						break;
					}
				}
				if (has_breakpoint) {
					imgui::drawRectFilled(ui, pos.cursor.x, pos.cursor.y, pos.cursor.x + s.glyph_width*2, pos.cursor.y + s.line_height, 0xff0000aa);
				}

				imgui::textColored(ui, color, (String)buffer[:3]);
				if (imgui::isItemHovered(ui) && imgui::isMouseClicked(ui)) {
					state.editing_next = addr;
				}
			}
			if (imgui::isItemHovered(ui)) {
				self.mouse_hovered = true;
				self.mouse_hovered_addr = addr;
			}
		}
		if (!self.opt_show_ascii) continue;
		imgui::sameLine(ui, s.ascii_min_x);
		imgui::Layout pos;
		imgui::getLayout(ui, &pos);
		float mouse_offset = pos.mouse.x - pos.cursor.x;
		usz mouse_addr = INVALID_ADDR;
		if (mouse_offset >= 0 && mouse_offset < (float)row_count * s.glyph_width) {
			mouse_addr = row + (usz)(mouse_offset / s.glyph_width);
		}
		imgui::pushId(ui, (usz)line);
		bool clicked = imgui::invisibleButton(ui, "ascii", s.ascii_max_x - s.ascii_min_x, s.line_height);
		if (imgui::isItemHovered(ui) && mouse_addr != INVALID_ADDR) {
			self.mouse_hovered = true;
			self.mouse_hovered_addr = mouse_addr;
			if (clicked) state.editing_next = mouse_addr;
		}
		imgui::popId(ui);
		for (usz n = 0; n < row_count; n++) {
			usz addr = row + n;
			if (addr == self.data_editing_addr) {
				imgui::drawRectFilled(ui, pos.cursor.x, pos.cursor.y, pos.cursor.x + s.glyph_width, pos.cursor.y + s.line_height, state.style.frame_bg);
				imgui::drawRectFilled(ui, pos.cursor.x, pos.cursor.y, pos.cursor.x + s.glyph_width, pos.cursor.y + s.line_height, state.style.text_selected_bg);
			}
			else if (self.bg_color_fn) {
				imgui::drawRectFilled(ui, pos.cursor.x, pos.cursor.y, pos.cursor.x + s.glyph_width, pos.cursor.y + s.line_height,
					self.bg_color_fn(state.memory, addr, self.user_data));
			}
			char value = self.read_byte(state.memory, addr);
			char[1] display = {value >= 32 && value < 128 ? value : '.'};
			imgui::drawText(ui, pos.cursor.x, pos.cursor.y, display[0] == value ? state.style.text : disabled, (String)display[..]);
			pos.cursor.x += s.glyph_width;
		}
	}
}

fn void MemoryEditor.add_breakpoint(MemoryEditor* self, usz address){
	self.breakpoints = realloc(self.breakpoints, (self.breakpoints_count + 1) * Breakpoint::size);
	self.breakpoints[self.breakpoints_count].address = address;
	self.breakpoints[self.breakpoints_count].enabled = true;
	self.breakpoints_count++;
}

fn void MemoryEditor.draw_contents(MemoryEditor* self, imgui::Context* ui, char* memory, usz size, usz base = 0)
{

	const usz[9] MEMORY_AREA_STARTS = {
		MEMORY_AREA_ROM0,
		MEMORY_AREA_ROMX,
		MEMORY_AREA_VRAM,
		MEMORY_AREA_EXTERNAL_RAM,
		MEMORY_AREA_WORK_RAM,
		MEMORY_AREA_ECHO_RAM,
		MEMORY_AREA_OAM,
		MEMORY_AREA_IO,
		MEMORY_AREA_HIGH_RAM
	};
	const uint[9] MEMORY_AREA_COLORS = {
		0x888C8CFF, // ROM0
		0x888CFF8C, // ROMX
		0x88FF8C8C, // VRAM
		0x88FFFF8C, // EXTERNAL_RAM
		0x888CFFFF, // WORK_RAM
		0x88FF8CFF, // ECHO_RAM
		0x88888888, // OAM
		0x88444444, // IO
		0x888C8C8C  // HIGH_RAM
	};

	assert(memory != null || size == 0 || self.read_fn != null);
	Sizes s = self.calc_sizes(ui, size, base);
	usz line_count = size / (usz)self.cols + (usz)(size % (usz)self.cols != 0 ? 1 : 0);
	assert(line_count <= 0x7fffffff, "Memory has too many rows for ImGuiListClipper");
	imgui::pushId(ui, (usz)self	);
	defer imgui::popId(ui);
	self.contents_width_changed = false;
	self.mouse_hovered = false;
	self.mouse_hovered_addr = 0;
	if (self.data_editing_addr >= size) self.data_editing_addr = INVALID_ADDR;
	if (self.data_preview_addr >= size) self.data_preview_addr = INVALID_ADDR;
	DrawState state = {
		.editor = self, .ui = ui, .memory = memory, .size = size, .base = base,
		.sizes = s, .editing_next = INVALID_ADDR,
		.preview_size = self.opt_show_data_preview ? self.preview_data_type.byte_size() : 0
	};
	imgui::getStyleMetrics(ui, &state.style);
	imgui::Layout initial;
	imgui::getLayout(ui, &initial);
	float footer = max(self.opt_footer_extra_height, 0.0f);
	if (self.opt_show_options) footer += state.style.item_spacing_y + state.style.frame_height;
	bool show_preview = self.opt_show_data_preview;
	if (show_preview) footer += state.style.item_spacing_y + state.style.frame_height + state.style.line_spacing * 3;
	if (self.error.len > 0) footer += state.style.line_spacing;
	imgui::beginChild(ui, "##scrolling", 0, -footer, {.no_move = true, .no_nav_inputs = true, .no_nav_focus = true});
	imgui::Layout child;
	imgui::getLayout(ui, &child);

	if (self.goto_addr != INVALID_ADDR) {
		if (self.goto_addr < size) {
			imgui::setScrollY(ui, max(0.0f, (float)(self.goto_addr / (usz)self.cols) * s.line_height - child.available.y * 0.5f));
			self.data_editing_addr = self.data_preview_addr = self.goto_addr;
			self.data_editing_take_focus = true;
			self.error = "";
		}
		else {
			self.error = "Address is outside the memory range";
		}
		self.goto_addr = INVALID_ADDR;
	}
	if (self.data_editing_addr != INVALID_ADDR) {
		usz addr = self.data_editing_addr;
		if (imgui::isKeyPressed(ui, imgui::Key.UP_ARROW) && addr >= (usz)self.cols) {
			state.editing_next = addr - (usz)self.cols;
		}
		else if (imgui::isKeyPressed(ui, imgui::Key.DOWN_ARROW) && size - addr > (usz)self.cols) {
			state.editing_next = addr + (usz)self.cols;
		}
		else if (imgui::isKeyPressed(ui, imgui::Key.LEFT_ARROW) && addr > 0) {
			state.editing_next = addr - 1;
		}
		else if (imgui::isKeyPressed(ui, imgui::Key.RIGHT_ARROW) && addr + 1 < size) {
			state.editing_next = addr + 1;
		}
	}
	if (self.opt_show_ascii) {
		float x = child.window_pos.x + s.ascii_min_x - s.glyph_width;
		imgui::drawLine(ui, x, child.window_pos.y, x, child.window_pos.y + child.window_size.y, state.style.border);
	}
	imgui::pushStyleVar2(ui, imgui::StyleVar.FRAME_PADDING, 0, 0);
	imgui::pushStyleVar2(ui, imgui::StyleVar.ITEM_SPACING, 0, 0);
	int include_row = self.data_editing_addr == INVALID_ADDR ? -1 : (int)(self.data_editing_addr / (usz)self.cols);
	imgui::clipRows(ui, (int)line_count, s.line_height, include_row, &draw_rows, &state);
	imgui::popStyleVar(ui, 2);

	for (usz i = 0; i < MEMORY_AREA_STARTS.len; i++) {
		usz start = MEMORY_AREA_STARTS[i];
		usz end =  i + 1 < MEMORY_AREA_STARTS.len ? MEMORY_AREA_STARTS[i + 1] : state.base + state.size;
		if (start >= state.base && start < state.base + state.size) {
			float y = child.window_pos.y + ((float)(start - state.base) / (float)state.size) * child.window_size.y;
			float size_y = ((float)(end - start) / (float)state.size) * child.window_size.y;
			imgui::drawRectFilled(ui, child.window_pos.x + child.window_size.x - 1, y, child.window_pos.x + (child.window_size.x - 16), y + size_y, MEMORY_AREA_COLORS[i]);
		}
	}

	imgui::endChild(ui);
	imgui::Layout after_child;
	imgui::getLayout(ui, &after_child);
	imgui::setCursorPosX(ui, s.window_width);
	imgui::dummy(ui, 0, 0);
	imgui::setCursorScreenPos(ui, after_child.cursor.x, after_child.cursor.y);
	if (state.data_next && self.data_editing_addr != INVALID_ADDR && self.data_editing_addr + 1 < size) {
		state.editing_next = self.data_editing_addr + 1;
	}
	if (state.editing_next != INVALID_ADDR) {
		self.data_editing_addr = self.data_preview_addr = state.editing_next;
		self.data_editing_take_focus = true;
	}
	if (self.opt_show_options) {
		imgui::separator(ui);
		self.draw_options_line(ui, &state);
	}
	if (show_preview) {
		imgui::separator(ui);
		self.draw_preview_line(ui, &state);
	}
	if (self.error.len > 0) imgui::textColored(ui, 0xff4040ff, self.error);
	imgui::Layout end;
	imgui::getLayout(ui, &end);
	if (self.opt_show_options &&
		imgui::isMouseHoveringRect(ui, initial.cursor.x, initial.cursor.y, initial.cursor.x + child.window_size.x, end.cursor.y) &&
		imgui::isWindowHovered(ui, true) && imgui::isMouseReleased(ui, 1)) imgui::openPopup(ui, "OptionsPopup");
	if (self.opt_show_options && imgui::beginPopup(ui, "OptionsPopup")) {
		imgui::setNextItemWidth(ui, s.glyph_width * 7 + state.style.frame_padding_x * 2);
		if (imgui::dragInt(ui, "##cols", &self.cols, 0.2, 4, 32, "%d cols")) self.contents_width_changed = true;
		imgui::checkbox(ui, "Show Data Preview", &self.opt_show_data_preview);
		imgui::checkbox(ui, "Show HexII", &self.opt_show_hex_ii);
		if (imgui::checkbox(ui, "Show Ascii", &self.opt_show_ascii)) self.contents_width_changed = true;
		imgui::checkbox(ui, "Grey out zeroes", &self.opt_grey_out_zeroes);
		imgui::checkbox(ui, "Uppercase Hex", &self.opt_upper_case_hex);
		imgui::endPopup(ui);
	}
}

fn void MemoryEditor.draw_options_line(MemoryEditor* self, imgui::Context* ui, DrawState* state)
{
	Sizes s = state.sizes;
	if (imgui::button(ui, "Options")) imgui::openPopup(ui, "OptionsPopup");
	imgui::sameLine(ui);
	char[80] range;
	if (state.size == 0) {
		imgui::text(ui, "Range: empty");
	}
	else {
		ZString format = self.opt_upper_case_hex ? "Range %0*llX..%0*llX" : "Range %0*llx..%0*llx";
		libc::snprintf(&range, range.len, format, s.addr_digits, (ulong)state.base,
			s.addr_digits, (ulong)(state.base + state.size - 1));
		imgui::text(ui, ((ZString)&range).str_view());
	}
	imgui::sameLine(ui);
	imgui::setNextItemWidth(ui, (float)(s.addr_digits + 1) * s.glyph_width + state.style.frame_padding_x * 2);
	if (imgui::inputTextEx(ui, "##addr", &self.addr_input_buf, self.addr_input_buf.len,
		{.chars_hexadecimal = true, .enter_returns_true = true})) {
		String input = ((ZString)&self.addr_input_buf).str_view();
		if (try address = input.to_ulong(16)) {
			if (address >= state.base && address - state.base < state.size) {
				self.goto_addr = (usz)(address - state.base);
				self.highlight_min = self.highlight_max = INVALID_ADDR;
				self.error = "";
				return;
			}
		}
		self.error = "Enter a hexadecimal address inside the memory range";
	}
}

fn void MemoryEditor.draw_preview_line(MemoryEditor* self, imgui::Context* ui, DrawState* state)
{
	Sizes s = state.sizes;
	imgui::alignTextToFramePadding(ui);
	imgui::text(ui, "Preview as:");
	imgui::sameLine(ui);
	imgui::setNextItemWidth(ui, s.glyph_width * 10 + state.style.frame_padding_x * 2 + state.style.inner_spacing_x);
	if (imgui::beginCombo(ui, "##type", self.preview_data_type.label())) {
		for (int i = 0; i < 10; i++) {
			DataType type = (DataType)i;
			if (imgui::selectable(ui, type.label(), self.preview_data_type == type)) self.preview_data_type = type;
		}
		imgui::endCombo(ui);
	}
	imgui::sameLine(ui);
	imgui::setNextItemWidth(ui, s.glyph_width * 6 + state.style.frame_padding_x * 2 + state.style.inner_spacing_x);
	if (imgui::beginCombo(ui, "##endianness", self.preview_endianness == LITTLE ? "LE" : "BE")) {
		if (imgui::selectable(ui, "LE", self.preview_endianness == LITTLE)) self.preview_endianness = LITTLE;
		if (imgui::selectable(ui, "BE", self.preview_endianness == BIG)) self.preview_endianness = BIG;
		imgui::endCombo(ui);
	}
	const ZString[3] LABELS = {"Dec", "Hex", "Bin"};
	const DataFormat[3] FORMATS = {DEC, HEX, BIN};
	for (int i = 0; i < 3; i++) {
		char[128] buffer;
		String value = self.draw_preview_data(self.data_preview_addr, state.memory, state.size,
			self.preview_data_type, FORMATS[i], &buffer);
		imgui::text(ui, LABELS[i].str_view());
		imgui::sameLine(ui, s.glyph_width * 6);
		imgui::text(ui, value);
	}
}