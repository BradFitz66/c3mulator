module emulator::joypad;
import std::io;
import emulator::interrupts;
import emulator::cpu;
import emulator::memory;
import sdl3;

const ushort JOYPAD_REGISTER = 0xFF00;

macro check_button(button,down,flag,cpu){
	if(button!=(char)down){
		if(!flag && button && !down){
			interrupts::interrupt_raise_flag(cpu, interrupts::InterruptFlags.JOYPAD);
		}
		button = (char)down;
	}
}

struct Joypad {
	bool a;
	bool b;
	bool select;
	bool start;
	bool up;
	bool down;
	bool left;
	bool right;
}

fn Joypad* Joypad.init(Joypad* self){
	*self = {
		.a = false,
		.b = false,
		.select = false,
		.start = false,
		.up = false,
		.down = false,
		.left = false,
		.right = false
	};
	return self;
}

fn char Joypad.read(Joypad* self, Cpu* cpu){
	char val = (cpu.memory.data[JOYPAD_REGISTER] & 0x30) | 0xCF;
	bool action_buttons = memory::check_bit(val, 5)==1;
	bool direction_buttons = memory::check_bit(val, 4)==1;
	if(action_buttons && direction_buttons){
		val |= 0x0F;
	}
	else{
		if(!action_buttons){
			if(self.start) memory::@clear_bit(val, 3);
			if(self.select) memory::@clear_bit(val, 2);
			if(self.b) memory::@clear_bit(val, 1);
			if(self.a) memory::@clear_bit(val, 0);
		}
		if(!direction_buttons){
			if(self.down) memory::@clear_bit(val, 3);
			if(self.up) memory::@clear_bit(val, 2);
			if(self.left) memory::@clear_bit(val, 1);
			if(self.right) memory::@clear_bit(val, 0);
		}
	}
	return val;
}


fn void Joypad.write(Joypad* self, char value, Cpu* cpu){
	char previous = self.read(cpu);
	cpu.memory.data[JOYPAD_REGISTER] = value & 0x30;
	char current = self.read(cpu);
	if ((previous & ~current & 0x0F) != 0) {
		interrupts::interrupt_raise_flag(cpu, interrupts::InterruptFlags.JOYPAD);
	}
}


fn void Joypad.on_button_pressed(Joypad* self, Cpu* cpu, char button, bool down, bool directional){
	char previous = self.read(cpu);
	if(directional){
		switch((SdlScancode)button){
			case SdlScancode.W:
				self.up = down;
			case SdlScancode.S:
				self.down = down;
			case SdlScancode.A:
				self.left = down;
			case SdlScancode.D:
				self.right = down;
		}
	}
	else{
		switch((SdlScancode)button){
			case SdlScancode.LSHIFT:
				self.a = down;
			case SdlScancode.SPACE:
				self.b = down;
			case SdlScancode.Z:
				self.start = down;
			case SdlScancode.X:
				self.select = down;
		}
	}
	if((previous & ~self.read(cpu) & 0x0F) != 0){
		interrupts::interrupt_raise_flag(cpu, interrupts::InterruptFlags.JOYPAD);
	}
}