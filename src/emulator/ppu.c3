module emulator::ppu;
import emulator::app::gfx;
import sdl3;
import emulator::interrupts;
import emulator::memory;
import emulator::cpu;

const uint SCREEN_WIDTH = 160;
const uint SCREEN_HEIGHT = 144;
const uint RENDER_SCALE = 3;

const char LCDS_MODE_0_HBLANK     = 0;
const char LCDS_MODE_1_VBLANK     = 1;
const char LCDS_MODE_2_OAM_SEARCH = 2;
const char LCDS_MODE_3_DRAWING    = 3;

macro lcdc_enable_lcd         (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 7);
macro lcdc_window_tile_map    (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 6);
macro lcdc_window_enable      (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 5);
macro lcdc_tile_data_select   (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 4);
macro lcdc_bg_tile_map        (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 3);
macro lcdc_obj_size           (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 2);
macro lcdc_obj_enable         (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 1);
macro lcdc_bg_window_enable   (Ppu* ppu) => memory::check_bit(ppu.lcd_registers.control, 0);

macro char lcds_line_compare_equals_line_interrupt_enable(Ppu* ppu) => (char)memory::check_bit(ppu.lcd_registers.status,  6  );
macro char lcds_mode_2_state_interrupt_enable            (Ppu* ppu) => (char)memory::check_bit(ppu.lcd_registers.status,  5  );
macro char lcds_mode_1_state_interrupt_enable            (Ppu* ppu) => (char)memory::check_bit(ppu.lcd_registers.status,  4  );
macro char lcds_mode_0_state_interrupt_enable            (Ppu* ppu) => (char)memory::check_bit(ppu.lcd_registers.status,  3  );
macro char lcds_coincidence_flag                         (Ppu* ppu) => (char)memory::check_bit(ppu.lcd_registers.status,  2  );
macro char lcds_mode                                     (Ppu* ppu) =>                  (ppu.lcd_registers.status & 0x3);


struct LcdRegisters {
	char control;
	char status;
	char scroll_x;
	char scroll_y;
	char line; 
	char line_compare; 
	char oam_dma;
	char bg_palette;
	char obj_palette_0;
	char obj_palette_1; 
	char window_y; 
	char window_x; 
}

struct OamData{
	char y;
	char x;
	char tile_id;
	char attributes;
}

struct OamBufferData{
	char oam_id;
	bool drawn;
}

struct PixelFifoData{
	char color;
	bool sprite;
	char sprite_color;
	char sprite_palette;
	bool sprite_bg_priority;
	char sprite_x;
	char sprite_oam_id;
}

struct PpuState{
	LcdRegisters lcd_registers;
	char[SCREEN_WIDTH * SCREEN_HEIGHT] framebuffer;
	char[4] bg_palette;
	char[4] obj_palette_0;
	char[4] obj_palette_1;
	char[8] pixel_buffer;
	char[2] fetcher_tile_data;
	PixelFifoData[16] pixel_fifo;
	OamBufferData[10] oam_buffer;
	char oam_buffer_count;
	char oam_search_index;
	char oam_sprite_fetcher_idx;
	char fetcher_internal_clock;
	char fetcher_window_line_counter;
	char fetcher_internal_x_pos;
	char pixel_fifo_cursor;
	char pixel_fifo_occupancy;
	char discard_pixels;
	ushort fetcher_tile_no;
	ushort scanline;
	short shifter_pixel_x;
	bool rendered_frame;
	bool first_frame_after_lcd_enable;
	bool fetcher_sprite_active;
	bool fetcher_first_steps;
	bool fetcher_window_pixels;
	bool stat_signal;
}

struct Ppu{
	inline PpuState state;
	Cpu* cpu;
}

fn Ppu* Ppu.init(Ppu* self){
	*self = {};
	return self;
}

fn void Ppu.reset(Ppu* self){
	Cpu* cpu = self.cpu;
	*self = {.cpu = cpu};
	self.lcd_registers.control = 0x91;
	self.lcd_registers.status = 0x86;
	self.lcd_registers.line = 0;
	self.lcd_registers.line_compare = 0;
	self.lcd_registers.oam_dma = 0xFF;
	self.lcd_registers.bg_palette = 0xFC;
	self.lcd_registers.obj_palette_0 = 0xFF;
	self.lcd_registers.obj_palette_1 = 0xFF;
	self.lcd_registers.window_y = 0;
	self.lcd_registers.window_x = 0;
	self.scanline = 0;
	self.oam_buffer_count = 0;
	self.rendered_frame = false;
	self.first_frame_after_lcd_enable = false;
	self.on_palette_write(0xFF47);
	self.on_palette_write(0xFF48);
	self.on_palette_write(0xFF49);
}

fn void Ppu.advance_clocks(Ppu* self, uint clocks){
	if (lcdc_enable_lcd(self) == 0){
		return;
	}
	for(uint c = 0; c<clocks; c++){
		char ppu_mode = (char)lcds_mode(self);
		switch(ppu_mode){
			case LCDS_MODE_0_HBLANK:
				if(self.first_frame_after_lcd_enable && self.lcd_registers.line == 0){
					if(self.scanline == 79){
						self.set_lcd_mode(LCDS_MODE_3_DRAWING);
					}
					else if(self.scanline == 451){
						self.scanline = 0;
						self.lcd_registers.line++;
						self.set_lcd_mode(LCDS_MODE_2_OAM_SEARCH);
						self.check_line_compare();
						continue;
					}
				}
				if(self.scanline == 455){
					self.scanline = 0;
					self.lcd_registers.line++;
					self.check_line_compare();
					if(self.lcd_registers.line == 144){
						self.set_lcd_mode(LCDS_MODE_1_VBLANK);
						interrupts::interrupt_raise_flag(self.cpu, InterruptFlags.VBLANK);
						self.rendered_frame = true;
					}
					else{
						self.set_lcd_mode(LCDS_MODE_2_OAM_SEARCH);
					}
					continue;
				}

				break;
			case LCDS_MODE_1_VBLANK:
				if(self.lcd_registers.line == 153 && self.scanline == 3){
					self.lcd_registers.line = 0;
					self.check_line_compare();
				}
				if(self.scanline == 455){
					self.scanline = 0;
					if(self.lcd_registers.line == 0){
						self.fetcher_window_line_counter = 0;
						self.set_lcd_mode(LCDS_MODE_2_OAM_SEARCH);
						self.first_frame_after_lcd_enable = false;
					}
					else{
						self.lcd_registers.line++;
					}
					continue;
				}
				break;
			case LCDS_MODE_2_OAM_SEARCH:
				self.oam_search_tick();
				if(self.scanline == 79){
					self.set_lcd_mode(LCDS_MODE_3_DRAWING);
				}
				break;
			case LCDS_MODE_3_DRAWING:
				self.fetcher_tick();
				self.shifter_tick();
				break;
		}
		self.scanline++;
	}
}

fn void Ppu.check_line_compare(Ppu* self){
	if(lcdc_enable_lcd(self) == 0){
		self.stat_signal = false;
		return;
	}
	if (self.lcd_registers.line == self.lcd_registers.line_compare){
		memory::@change_bit(self.lcd_registers.status, 1, 2);
		if((self.lcd_registers.line == self.lcd_registers.line_compare && lcds_line_compare_equals_line_interrupt_enable(self))){
			interrupts::interrupt_raise_flag(self.cpu, InterruptFlags.LCD_STAT);
		}
	}
	else{
		memory::@change_bit(self.lcd_registers.status, 0, 2);
	}
	self.check_stat_signal();
}

fn void Ppu.check_stat_signal(Ppu* self){
	if(lcdc_enable_lcd(self) == 0){
		self.stat_signal = false;
		return;
	}
	char mode = (char)lcds_mode(self);
	bool signal = (mode == LCDS_MODE_0_HBLANK     && lcds_mode_0_state_interrupt_enable(self)==1) ||
				  (mode == LCDS_MODE_1_VBLANK     && lcds_mode_1_state_interrupt_enable(self)==1) ||
				  (mode == LCDS_MODE_2_OAM_SEARCH && lcds_mode_2_state_interrupt_enable(self)==1);
	if(signal && self.lcd_registers.line == self.lcd_registers.line_compare)
	{
		interrupts::interrupt_raise_flag(self.cpu, InterruptFlags.LCD_STAT);
	}
	self.stat_signal = signal;
}

fn void Ppu.on_line_compare_write(Ppu* self, char value){
	self.lcd_registers.line_compare = value;
	if(lcdc_enable_lcd(self) == 1){
		self.check_line_compare();
	}
}

fn void Ppu.oam_search_tick(Ppu* self){
	if (self.scanline % 2 == 0 || self.oam_buffer_count == 10){
		return;
	}
	char sprite_height = lcdc_obj_size(self) == 1 ? 16 : 8;
	ushort attrib_data_idx = (ushort)self.oam_search_index * 4;
	OamData* sprite = (OamData*)&self.cpu.memory.data[0xFE00 + attrib_data_idx];
	short y = (short)sprite.y - 16;
	short line_y = self.lcd_registers.line;
	if(line_y >= y && line_y < y + sprite_height){
		self.oam_buffer[self.oam_buffer_count].oam_id = self.oam_search_index;
		self.oam_buffer[self.oam_buffer_count].drawn = false;
		self.oam_buffer_count++;
	}
	self.oam_search_index++;
}

fn void Ppu.set_lcd_mode(Ppu* self, char mode){
	char current_mode = lcds_mode(self);
	char prev_status = self.lcd_registers.status;
	char new_status = (prev_status & 0b11111100) | mode;
	self.lcd_registers.status = new_status;
	if (current_mode != mode){
		self.check_line_compare();
		switch(mode) {
			case LCDS_MODE_1_VBLANK:
				self.fetcher_reset();
				break;
			case LCDS_MODE_2_OAM_SEARCH:
				self.oam_search_index = 0;
				self.oam_buffer_count = 0;
				break;
			case LCDS_MODE_3_DRAWING:
				self.fetcher_reset();
				self.shifter_pixel_x = -8;
				self.discard_pixels = self.lcd_registers.scroll_x & 7;
				self.fetcher_first_steps = true;
				break;
		}
	}

}

fn void Ppu.on_lcd_control_write(Ppu* self, char value){
	bool previous_lcd_enable = lcdc_enable_lcd(self) == 1;
	self.lcd_registers.control = value;
	bool current_lcd_enable = lcdc_enable_lcd(self) == 1;
	if (previous_lcd_enable != current_lcd_enable){
		self.scanline = 0;
		self.lcd_registers.line = 0;
		self.fetcher_reset();
		self.fetcher_window_line_counter = 0;
		self.oam_search_index = 0;
		self.oam_buffer_count = 0;
		self.rendered_frame = false;
		self.set_lcd_mode(LCDS_MODE_0_HBLANK);
		self.first_frame_after_lcd_enable = current_lcd_enable;
		self.check_line_compare();
	}
}

fn void Ppu.on_lcd_status_write(Ppu* self, char value){
	char prev_value = self.lcd_registers.status;
	char new_value = (prev_value & 0b10000111) | (value & 0b01111000);
	self.lcd_registers.status = new_value;
	self.check_stat_signal();
}

fn void Ppu.extract_palette_data(Ppu* self, ushort addr, char[] palette){
	char pal = self.cpu.memory.memory_bus_read(addr, self.cpu);
	for(char i = 0; i < 4; i++){
		palette[i] = (pal >> (i * 2)) & 3;
	}
}

fn void Ppu.on_palette_write(Ppu* self, ushort addr){
	switch(addr){
		case 0xFF47:
			self.extract_palette_data(addr, self.bg_palette[..]);
			break;
		case 0xFF48:
			self.extract_palette_data(addr, self.obj_palette_0[..]);
			break;
		case 0xFF49:
			self.extract_palette_data(addr, self.obj_palette_1[..]);
			break;
	}
}

fn void Ppu.fetcher_tick(Ppu* self){
	if(self.fetcher_internal_clock < 7) self.fetcher_internal_clock++;
	if(self.fetcher_internal_clock == 2){
		if(self.fetcher_sprite_active){
			OamData* sprite = (OamData*)&self.cpu.memory.data[0xFE00 + (ushort)self.oam_buffer[self.oam_sprite_fetcher_idx].oam_id * 4];
			self.fetcher_tile_no = lcdc_obj_size(self) == 1 ? sprite.tile_id & 0xFE : sprite.tile_id;
		}
		else{
			if(!self.fetcher_window_pixels){
				ushort tile_map_base = lcdc_bg_tile_map(self) == 0 ? 0x9800 : 0x9C00;
				ushort tile_x_offset = (self.fetcher_internal_x_pos + (self.lcd_registers.scroll_x / 8)) & 0x1F;
				ushort tile_y_offset = 32 * (((self.lcd_registers.line + (ushort)self.lcd_registers.scroll_y) & 0xFF) / 8);
				ushort tile_address = (tile_x_offset + tile_y_offset) & 0x3FF;
				self.fetcher_tile_no = self.cpu.memory.data[tile_map_base + tile_address];
			}
			else{
				ushort tile_map_base = lcdc_window_tile_map(self) == 0 ? 0x9800 : 0x9C00;
				ushort tile_x_offset = self.fetcher_internal_x_pos & 0x1F;
				ushort tile_y_offset = 32 * (self.fetcher_window_line_counter / 8);
				ushort tile_address = (tile_x_offset + tile_y_offset) & 0x3FF;
				self.fetcher_tile_no = self.cpu.memory.data[tile_map_base + tile_address];

			}
		}
	}
	else if(self.fetcher_internal_clock == 4 || self.fetcher_internal_clock == 6){
		bool high_byte = self.fetcher_internal_clock == 6;
		if(self.fetcher_sprite_active){
			OamData* sprite = (OamData*)&self.cpu.memory.data[0xFE00 + (ushort)self.oam_buffer[self.oam_sprite_fetcher_idx].oam_id * 4];
			int tile_data_offset = self.fetcher_tile_no * 16;
			bool flip_y = memory::check_bit(sprite.attributes, 6) == 1;
			int height = lcdc_obj_size(self) == 1 ? 16 : 8;
			int row = (int)self.lcd_registers.line - ((int)sprite.y - 16);
			int offset = 2 * (flip_y ? height - 1 - row : row);
			int pixel_data_address = tile_data_offset + offset + (high_byte ? 1 : 0);
			self.fetcher_tile_data[high_byte ? 1 : 0] = self.cpu.memory.data[0x8000 + pixel_data_address];
		}
		else{
			int tile_base = lcdc_tile_data_select(self) == 1 ? 0x8000 : 0x9000;
			int tile_index = lcdc_tile_data_select(self) == 1 ? (int)self.fetcher_tile_no : (int)(ichar)self.fetcher_tile_no;
			int tile_data_offset = tile_index * 16;
			ushort offset = 0;
			int pixel_data_address = 0;
			if(!self.fetcher_window_pixels){
				offset = 2 * ((self.lcd_registers.line + self.lcd_registers.scroll_y) % 8);
				pixel_data_address = tile_data_offset + offset + (high_byte ? 1 : 0);
			}else{
				offset = 2 * ((self.fetcher_window_line_counter) % 8);
				pixel_data_address = tile_data_offset + offset + (high_byte ? 1 : 0);
			}
			self.fetcher_tile_data[high_byte ? 1 : 0] = self.cpu.memory.data[tile_base + pixel_data_address];
		}
	}
	if(self.fetcher_internal_clock >= 6){
		if(self.fetcher_sprite_active){
			char oam_id = self.oam_buffer[self.oam_sprite_fetcher_idx].oam_id;
			OamData* sprite = (OamData*)&self.cpu.memory.data[0xFE00 + (ushort)oam_id * 4];
			bool sprite_uses_palette_1 = memory::check_bit(sprite.attributes, 4) == 1;
			bool sprite_flip_x = memory::check_bit(sprite.attributes, 5) == 1;
			bool sprite_bg_priority = memory::check_bit(sprite.attributes, 7) == 1;
			for(char column = 0; column < 8; column++){
				char right_bit = (self.fetcher_tile_data[0] & (0b10000000 >> column)) >> (7 - column);
				char left_bit = (self.fetcher_tile_data[1] & (0b10000000 >> column)) >> (7 - column);
				char pixel_value = (left_bit << 1) | right_bit;
				int offset = (int)sprite.x - 8 + (sprite_flip_x ? 7 - column : column) - self.shifter_pixel_x;
				if(offset < 0 || offset >= self.pixel_fifo_occupancy) continue;
				char index = (char)((self.pixel_fifo_cursor + offset) % 16);
				PixelFifoData* pixel = &self.pixel_fifo[index];
				if(pixel_value > 0 && (!pixel.sprite || sprite.x < pixel.sprite_x ||
					(sprite.x == pixel.sprite_x && oam_id < pixel.sprite_oam_id)))
				{
					pixel.sprite = true;
					pixel.sprite_color = pixel_value;
					pixel.sprite_palette = sprite_uses_palette_1 ? 1 : 0;
					pixel.sprite_bg_priority = sprite_bg_priority;
					pixel.sprite_x = sprite.x;
					pixel.sprite_oam_id = oam_id;
				}
			}
			self.oam_buffer[self.oam_sprite_fetcher_idx].drawn = true;
			self.fetcher_internal_clock = 0;
			self.fetcher_sprite_active = false;
		}
		else if (self.pixel_fifo_occupancy <= 8){
			for (char column = 0; column<8; column++){
				char index = (self.pixel_fifo_cursor + self.pixel_fifo_occupancy) % 16;
				char right_bit = (self.fetcher_tile_data[0] & (0b10000000 >> column)) >> (7 - column);
				char left_bit = (self.fetcher_tile_data[1] & (0b10000000 >> column)) >> (7 - column);
				char bg_pixel_value = (left_bit << 1) | right_bit;
				self.pixel_fifo[index] = {.color = lcdc_bg_window_enable(self) == 1 ? bg_pixel_value : 0};
				self.pixel_fifo_occupancy++;
			}
			self.fetcher_internal_clock = 0;
			if(!self.fetcher_first_steps){
				self.fetcher_internal_x_pos++;
			}
			else{
				self.fetcher_first_steps = false;
			}
		}
	}
}

fn void Ppu.shifter_tick(Ppu* self){
	if (self.fetcher_sprite_active)
	{
		return;
	}
	if (self.pixel_fifo_occupancy <= 8)
	{
		return; 
	}
	if (self.shifter_pixel_x >= 0 && lcdc_bg_window_enable(self) == 1 &&
		lcdc_window_enable(self) == 1 && self.lcd_registers.line >= self.lcd_registers.window_y &&
		self.shifter_pixel_x >= (int)self.lcd_registers.window_x - 7 && !self.fetcher_window_pixels)
	{
		self.fetcher_reset();
		self.fetcher_window_pixels = true;
		self.discard_pixels = self.lcd_registers.window_x < 7 ? 7 - self.lcd_registers.window_x : 0;
		for(char i = 0; i < self.oam_buffer_count; i++){
			self.oam_buffer[i].drawn = false;
		}
		return;
	}
	if (self.discard_pixels > 0)
	{
		self.discard_pixels--;
		self.pixel_fifo_occupancy--;
		self.pixel_fifo_cursor = (self.pixel_fifo_cursor + 1) % 16;
		return;
	}
	
	if (self.shifter_pixel_x >= 0 && lcdc_obj_enable(self) == 1 && self.oam_buffer_count > 0)
	{
		for (char i = 0; i < self.oam_buffer_count; i++)
		{
			if (self.oam_buffer[i].drawn) continue;
			OamData* sprite = (OamData*)&self.cpu.memory.data[0xFE00 + (ushort)self.oam_buffer[i].oam_id * 4];
			if (sprite.x <= self.shifter_pixel_x + 8 &&
				sprite.x > self.shifter_pixel_x)
			{
				self.oam_sprite_fetcher_idx = i;
				self.fetcher_internal_clock = 0; 
				self.fetcher_sprite_active = true;
				return;
			}
		}
	}
	if (self.shifter_pixel_x >= 0) 
	{
		char pixel_value = lcdc_bg_window_enable(self) == 1 ? self.pixel_fifo[self.pixel_fifo_cursor].color : 0;
		short screen_index = (self.lcd_registers.line * 160) + self.shifter_pixel_x;
		PixelFifoData* pixel = &self.pixel_fifo[self.pixel_fifo_cursor];
		if (lcdc_obj_enable(self) == 1 && pixel.sprite && !(pixel.sprite_bg_priority && pixel_value > 0))
		{
			self.framebuffer[screen_index] = pixel.sprite_palette == 1
				? self.obj_palette_1[pixel.sprite_color] : self.obj_palette_0[pixel.sprite_color];
		}
		else
		{
			char paletted_pixel_value_bg = lcdc_bg_window_enable(self) == 1 ? self.bg_palette[pixel_value] : 0;
			self.framebuffer[screen_index] = paletted_pixel_value_bg;
		}
	}

	self.shifter_pixel_x++;
	self.pixel_fifo_occupancy--;
	self.pixel_fifo_cursor = (self.pixel_fifo_cursor + 1) % 16;
	if (self.shifter_pixel_x == 160)
	{
		self.shifter_pixel_x = -8;
		self.pixel_fifo_cursor = 0;
		self.pixel_fifo_occupancy = 0;
		self.fetcher_internal_x_pos = 0;
		self.fetcher_internal_clock = 0;
		self.fetcher_first_steps = true;
		if (self.fetcher_window_pixels)
		{
			self.fetcher_window_line_counter++;
		}
		self.set_lcd_mode(LCDS_MODE_0_HBLANK);
	}	
}

fn void Ppu.fetcher_reset(Ppu* self){
	self.fetcher_sprite_active = false;
	self.fetcher_internal_clock = 0;
	self.fetcher_internal_x_pos = 0;
	self.fetcher_window_pixels = false;
	self.fetcher_first_steps = false;
	self.discard_pixels = 0;
	self.fetcher_tile_no = 0;
	self.fetcher_tile_data = {};
	self.pixel_fifo = {};
	self.pixel_fifo_occupancy = 0;
	self.pixel_fifo_cursor = 0;
}

