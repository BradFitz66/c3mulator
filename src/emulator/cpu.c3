module emulator::cpu;
import emulator::ppu;
import emulator::instructions;
import emulator::cartridge;
import emulator::gameboy;
import emulator::timer;
import emulator::interrupts;
import emulator::memory;
import emulator::joypad;
import emulator::imgui::memory_editor;
import emulator::apu;
import std::collections;
import std::io::file;
import std::core::mem;
import std::core::dstring;



bitstruct Registers : char[12] @overlap @littleendian {
	char f   : 0..7;   char a   : 8..15;  ushort af : 0..15;
	char c   : 16..23; char b   : 24..31; ushort bc : 16..31;
	char e   : 32..39; char d   : 40..47; ushort de : 32..47;
	char l   : 48..55; char h   : 56..63; ushort hl : 48..63;
	char spl : 64..71; char sph : 72..79; ushort sp : 64..79;
	char pclo: 80..87; char pchi: 88..95; ushort pc : 80..95;
}

constset Flags : char {
	ZERO_FLAG = 7,
	SUBTRACT_FLAG = 6,
	HALF_CARRY_FLAG = 5,
	CARRY_FLAG = 4,
	Z = 7,
	N = 6,
	H = 5,
	C = 4,
}

constset CpuHaltState : char {
	CPU_NORMAL = 0,
	CPU_HALTED = 1,
	CPU_STOPPED = 2
}

struct CpuState{
	char current_opcode;
	char interrupt_enable_ime_delay;
	ulong instruction_count;
	ulong cpu_clocks;
	bool master_interrupts_enabled;
	bool halt_bug;
	bool running_prefixed_instruction;
	CpuHaltState halt_state;
	Registers registers;
}

struct Cpu
{
	inline CpuState state;
	DString serial_out;
	bool hit_breakpoint;
	bool breakpoint_bypass_pending;
	ushort breakpoint_bypass_pc;
	String current_instruction_disasm;

	HashMap{usz, Breakpoint} breakpoints;
	Instruction current_instruction;
	InstructionExecute current_instruction_execute;
	Cartridge* cartridge;
	Memory* memory;
	Timer* timer;
	Apu* apu;
	Ppu* ppu;
	Joypad* joypad;
}

struct InstructionPreview
{
	char opcode;
	bool prefixed;
	String disasm;
}

fn InstructionPreview Cpu.peek_instruction(Cpu* cpu)
{
	ushort pc = cpu.registers.pc;
	char opcode = cpu.memory.memory_bus_read(pc, cpu);
	if (opcode == 0xCB) {
		ushort prefix_pc = cpu.halt_bug ? pc : (ushort)(pc + 1);
		opcode = cpu.memory.memory_bus_read(prefix_pc, cpu);
		return { opcode, true, instructions_prefixed::INSTRUCTION_PREFIXES[opcode].disasm };
	}
	return { opcode, false, instructions::INSTRUCTIONS[opcode].disasm };
}

fn Cpu* Cpu.init(Cpu* cpu)
{
	cpu.current_opcode = 0;
	cpu.instruction_count = 0;
	cpu.current_instruction_execute=null;
	cpu.cpu_clocks = 0;
	cpu.serial_out.init(mem);
	if(!cpu.breakpoints.is_initialized()){
		cpu.breakpoints.init(mem,16);
	}
	cpu.halt_state = CPU_NORMAL;
	cpu.halt_bug = false;
	cpu.hit_breakpoint = false;
	cpu.breakpoint_bypass_pending = false;
	cpu.interrupt_enable_ime_delay = 0;
	cpu.master_interrupts_enabled = false;
	cpu.memory = mem::new(Memory).init();
	cpu.timer = mem::new(Timer).init(cpu);
	cpu.apu = mem::new(Apu).init(cpu.memory);

	return cpu;
}

fn void Cpu.tick(Cpu* cpu, GameBoy* console)
{
	if (cpu.hit_breakpoint) return;
	if(cpu.halt_state == CPU_NORMAL){
		bool bypass = cpu.breakpoint_bypass_pending && cpu.breakpoint_bypass_pc == cpu.registers.pc;
		cpu.breakpoint_bypass_pending = false;
		if (!bypass) {
			if (try breakpoint = cpu.breakpoints.get((usz)cpu.registers.pc)) {
				if (breakpoint.enabled) {
					cpu.hit_breakpoint = true;
					return;
				}
			}
		}
		cpu.fetch(console);
		cpu.execute(console);
		cpu.instruction_count++;
	}
	else{
		cpu.advance_clocks(4); 
	}
	interrupts::interrupt_service_routine(cpu);
}

fn void Cpu.resume_from_breakpoint(Cpu* cpu)
{
	if (cpu.hit_breakpoint) {
		cpu.breakpoint_bypass_pc = cpu.registers.pc;
		cpu.breakpoint_bypass_pending = true;
		cpu.hit_breakpoint = false;
	}
}

fn void Cpu.fetch(Cpu* cpu,GameBoy* console)
{
	cpu.current_opcode = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
	bool is_prefixed = cpu.current_opcode == 0xCB;	
	cpu.current_instruction_disasm = is_prefixed ? instructions_prefixed::INSTRUCTION_PREFIXES[cpu.current_opcode].disasm : instructions::INSTRUCTIONS[cpu.current_opcode].disasm;
	if(cpu.halt_bug){
		cpu.registers.pc--;
		cpu.halt_bug = false;
	}

	if(is_prefixed){
		cpu.advance_clocks(4);  
		cpu.current_opcode = cpu.memory.memory_bus_read(cpu.registers.pc++, cpu);
		cpu.current_instruction_execute = instructions_prefixed::INSTRUCTION_PREFIXES[cpu.current_opcode].execute;
	}
	else {
		cpu.current_instruction_execute = instructions::INSTRUCTIONS[cpu.current_opcode].execute;
	}

}

fn void Cpu.set_flag(Cpu* cpu, Flags flag, char value) {
	cpu.registers.f = (cpu.registers.f & ~(1 << (char)flag)) | ((value & 1) << (char)flag);
}

fn char Cpu.get_flag(Cpu* cpu, Flags flag) {
	return (cpu.registers.f >> (char)flag) & 1;
}

fn bool Cpu.execute(Cpu* cpu, GameBoy* console)
{
	if (cpu.current_instruction_execute == null) {
		Instruction i = instructions::INSTRUCTIONS[cpu.current_opcode];
		
		Registers temp_regs = cpu.registers;
		temp_regs.pc--;

		io::printf("Unknown opcode 0x%02X (%s)  at PC: 0x%02X%02X\n", cpu.current_opcode, instructions::INSTRUCTIONS[cpu.current_opcode].disasm, temp_regs.pchi, temp_regs.pclo);
		return false;
	}

	cpu.current_instruction_execute(cpu);
	return true;
}

fn void Cpu.reset(Cpu* cpu)
{
	cpu.serial_out.clear();
	cpu.hit_breakpoint = false;
	cpu.breakpoint_bypass_pending = false;
	cpu.master_interrupts_enabled = false;
	cpu.interrupt_enable_ime_delay = 0;
	cpu.halt_bug = false;
	cpu.breakpoint_bypass_pc = 0;
	cpu.cpu_clocks = 0;
	cpu.current_opcode = 0;
	cpu.current_instruction_execute = null;
	cpu.current_instruction_disasm = "";
	cpu.halt_state = CPU_NORMAL;
	cpu.registers.af = 0x01B0;
	cpu.registers.bc = 0x0013;
	cpu.registers.de = 0x00D8;
	cpu.registers.hl = 0x014D;
	cpu.registers.sp = 0xFFFE;
	cpu.registers.pc = 0x0100;
}

fn void Cpu.advance_clocks(Cpu* cpu, char clocks)
{
	cpu.timer.advance(clocks, cpu);
	cpu.ppu.advance_clocks(clocks);
	cpu.apu.tick(clocks);
	cpu.cpu_clocks += clocks;

	if(cpu.interrupt_enable_ime_delay > 0){
		for (char c = 0; c < clocks; c++){
			cpu.interrupt_enable_ime_delay--;
			if (cpu.interrupt_enable_ime_delay == 0) {
				cpu.master_interrupts_enabled = true;
				break;
			}
		}
	}
}