

module emulator::imgui::debugger;
import emulator::apu;
import emulator::memory_bank_controllers;
import emulator::cartridge_type;
import emulator::instructions;
import emulator::imgui::memory_editor;
import emulator::gameboy;
import emulator::cartridge;
import emulator::cpu;
import emulator::memory;
import imgui;
import std::core::mem;
import std::core::dstring;
import std::io;


struct Debugger
{
	bool open;
	bool hit_breakpoint;
	bool stepping;
	bool rom_loaded;
	memory_editor::MemoryEditor mem_editor;
	char[] memory;
	usz memory_size;
	Cpu* cpu;
	CartridgeHeader* header_info;
}

fn char read_cpu_memory(char* memory @unused, usz offset, void* user_data)
{
	Cpu* cpu = (Cpu*)user_data;
	return cpu.memory.memory_bus_read((ushort)offset, cpu);
}

fn void write_cpu_memory(char* memory @unused, usz offset, char value, void* user_data)
{
	Cpu* cpu = (Cpu*)user_data;
	cpu.memory.memory_bus_write((ushort)offset, value, cpu);
}

fn String format_next_instruction(Cpu* cpu, InstructionPreview next)
{
	if (next.prefixed) return next.disasm;

	char length = instructions::INSTRUCTIONS[next.opcode].length;
	if (length <= 1) return next.disasm;

	ushort operand_pc = (ushort)(cpu.registers.pc + (cpu.halt_bug ? 0 : 1));
	char low = cpu.memory.memory_bus_read(operand_pc, cpu);
	if (length == 3) {
		char high = cpu.memory.memory_bus_read((ushort)(operand_pc + 1), cpu);
		ushort value = (ushort)((ushort)low | ((ushort)high << 8));
		String operand = string::format(tmem, "0x%04X", value);
		return next.disasm.treplace("n16", operand).treplace("a16", operand);
	}

	switch (next.opcode) {
		case 0x18:
		case 0x20:
		case 0x28:
		case 0x30:
		case 0x38:
		case 0xE8:
		case 0xF8:
			int offset = (int)(ichar)low;
			String operand = string::format(tmem, "%s%d", offset >= 0 ? "+" : "", offset);
			if (next.opcode == 0xF8) {
				return next.disasm.treplace("SP+e8", string::format(tmem, "SP%s", operand));
			}
			return next.disasm.treplace("e8", operand);
		default:
			String immediate = string::format(tmem, "0x%02X", low);
			return next.disasm.treplace("n8", immediate).treplace("a8", immediate);
	}
}

fn Debugger* Debugger.init(Debugger* dbg, char[] memory, usz memory_size, Cpu* cpu, CartridgeHeader* header_info){
	dbg.open = true;
	dbg.stepping = true;
	mem::free(dbg.mem_editor.breakpoints);
	dbg.mem_editor.init({.show_ascii = false, .grey_out_zeroes = true, .upper_case_hex = true,.visualize_memory_areas = true});
	dbg.mem_editor.read_fn = &read_cpu_memory;
	dbg.mem_editor.write_fn = &write_cpu_memory;
	dbg.mem_editor.user_data = cpu;
	dbg.memory = memory;
	dbg.memory_size = memory_size;
	dbg.cpu = cpu;
	dbg.header_info = header_info;
	return dbg;
}

fn void Debugger.draw(Debugger* dbg, imgui::Context* ui, GameBoy* gb){
	if (!dbg.open) return;
	imgui::Vec2 display_size = imgui::getIO(ui).display_size;
	if (imgui::begin(ui, "Debugger", &dbg.open)) {
		if(!gb.rom_loaded){
			imgui::text(ui, "No ROM loaded");
			imgui::end(ui);
			return;
		}
		imgui::text(ui, "CPU memory");
		if (imgui::beginChild(ui, "MemoryEditorChild", 0,400, {})) {
			memory_editor::MemoryEditor.draw_contents(&dbg.mem_editor, ui, dbg.memory, dbg.memory_size);
		}
		imgui::endChild(ui); 
		any mbc = gb.cartridge.mbc;
		
		switch(gb.cartridge.mbc.get_type()){
			case MbcType.MBC1:
				imgui::text(ui, string::format(tmem, "MBC1"));
				imgui::text(ui, string::format(tmem, "ROM Bank: %d", ((Mbc1*)mbc).rom_bank));
				imgui::text(ui, string::format(tmem, "ROM Bank Upper: %d", ((Mbc1*)mbc).rom_bank_upper));
				imgui::text(ui, string::format(tmem, "ROM Banking Mode: %d", ((Mbc1*)mbc).rom_banking_mode));
				imgui::text(ui, string::format(tmem, "RAM Enabled: %d", ((Mbc1*)mbc).ram_enabled));
				break;
			case MbcType.MBC2:
			//Not implemented (yet?)
				break;
			case MbcType.MBC3:
				imgui::text(ui, string::format(tmem, "MBC3"));
				imgui::text(ui, string::format(tmem, "ROM Bank: %d", ((Mbc3*)mbc).rom_bank));
				imgui::text(ui, string::format(tmem, "RAM Enabled: %d", ((Mbc3*)mbc).ram_enabled));
				break;
			case MbcType.MBC5:
				imgui::text(ui, string::format(tmem, "MBC5"));
				imgui::text(ui, string::format(tmem, "ROM Bank: %d", ((Mbc5*)mbc).rom_bank));
				imgui::text(ui, string::format(tmem, "RAM Enabled: %d", ((Mbc5*)mbc).ram_enabled));
				break;
			default:
				imgui::text(ui, string::format(tmem, "No MBC"));
				break;
		}
		imgui::separator(ui);
		imgui::text(ui, string::format(tmem, "Stepping: %s", dbg.stepping ? "Yes" : "No"));
		if (imgui::beginChild(ui, "BreakpointsChild", 0,100, {})) {
			imgui::text(ui, "Breakpoints");
			if (imgui::button(ui, "Add Breakpoint")){
				int selected = (int)dbg.mem_editor.data_editing_addr;
				bool already_exists = false;
				for (usz i = 0; i < (usz)dbg.mem_editor.breakpoints_count; i++) {
					if (dbg.mem_editor.breakpoints[i].address == (usz)selected) {
						already_exists = true;
						break;
					}
				}
				if (!already_exists && selected >= 0 && selected < (int)dbg.memory_size) {
					memory_editor::MemoryEditor.add_breakpoint(&dbg.mem_editor, (usz)selected);
					dbg.cpu.breakpoints.set((usz)selected, { .address = (usz)selected, .enabled = true });
				}
			}
			for (sz i = 0; i < dbg.mem_editor.breakpoints_count; i++) {
				String bp = string::format(tmem, "0x%x", dbg.mem_editor.breakpoints[i].address);
				ZString label = string::format(tmem, "##bp%d", i).zstr_tcopy();
				imgui::text(ui, bp);
				imgui::sameLine(ui);
				bool enabled = dbg.mem_editor.breakpoints[i].enabled;
				if (imgui::checkbox(ui, label, &enabled)) {
					dbg.mem_editor.breakpoints[i].enabled = enabled;
					dbg.cpu.breakpoints.set(dbg.mem_editor.breakpoints[i].address, { .address = dbg.mem_editor.breakpoints[i].address, .enabled = enabled });
				}
			}
		}


		imgui::endChild(ui); 
		if (imgui::beginChild(ui, "RegistersChild", 0,200, {})) {
			imgui::text(ui, "CPU");
			imgui::separator(ui);
			if (gb) {
				
				String af = string::format(tmem, "AF: 0x%x", gb.cpu.registers.af);
				String z_flag = string::format(tmem, "Z: %d", gb.cpu.get_flag(ZERO_FLAG));
				String n_flag = string::format(tmem, "N: %d", gb.cpu.get_flag(SUBTRACT_FLAG));
				String h_flag = string::format(tmem, "H: %d", gb.cpu.get_flag(HALF_CARRY_FLAG));
				String c_flag = string::format(tmem, "C: %d", gb.cpu.get_flag(CARRY_FLAG));
				String bc = string::format(tmem, "BC: 0x%x", gb.cpu.registers.bc);
				String de = string::format(tmem, "DE: 0x%x", gb.cpu.registers.de);
				String hl = string::format(tmem, "HL: 0x%x", gb.cpu.registers.hl);
				String sp = string::format(tmem, "SP: 0x%x", gb.cpu.registers.sp);
				String pc = string::format(tmem, "PC: 0x%x", gb.cpu.registers.pc);
				imgui::text(ui, "Registers");
				imgui::indent(ui, 10);
				imgui::text(ui, af);
				imgui::indent(ui, 10);
				imgui::text(ui, z_flag);
				imgui::text(ui, n_flag);
				imgui::text(ui, h_flag);
				imgui::text(ui, c_flag);
				imgui::unindent(ui, 10);

				imgui::text(ui, bc);
				imgui::text(ui, de);
				imgui::text(ui, hl);
				imgui::text(ui, sp);
				imgui::text(ui, pc);
				imgui::unindent(ui, 10);

				imgui::text(ui, string::format(tmem, "HALT State: %d", gb.cpu.halt_state));
			}
		}
		imgui::endChild(ui);
		imgui::separator(ui);
		if (imgui::beginChild(ui, "Next Instruction", 0, 75, {})) {
			InstructionPreview next = gb.cpu.peek_instruction();
			String opcode_str = next.prefixed
				? string::format(tmem, "Opcode: 0xCB 0x%02X", next.opcode)
				: string::format(tmem, "Opcode: 0x%02X", next.opcode);
			String mnemonic_str = string::format(tmem, "Mnemonic: %s", format_next_instruction(gb.cpu, next));
			
			imgui::text(ui, opcode_str);
			imgui::text(ui, mnemonic_str);

			
		}
		imgui::endChild(ui);
		imgui::separator(ui);
		if(imgui::beginChild(ui, "Serial Output", 0, 100, {})) {
			imgui::text(ui, "Serial Output");
			usz capacity = (usz)gb.cpu.serial_out.len() + 1;
			char* serial_output = (char*)gb.cpu.serial_out.zstr_view();
			imgui::inputTextMultiline(ui, "##serial_output", serial_output, capacity, -1, -1, {.read_only = true, .word_wrap = true});
		}
		imgui::endChild(ui);
		imgui::separator(ui);
		if(imgui::beginChild(ui, "APU", 0, 100, {})) {
			imgui::text(ui, "APU");
			Apu* apu = gb.cpu.apu;
			imgui::text(ui, string::format(tmem, "Power Status: 0x%x"     , apu.power_status     ()));
			imgui::text(ui, string::format(tmem, "SQ1 DAC Power: 0x%x"    , apu.sq1_dac_power    ()));
			imgui::text(ui, string::format(tmem, "SQ1 Env Volume: 0x%x"   , apu.sq1_env_volume   ()));
			imgui::text(ui, string::format(tmem, "SQ1 Sweep Period: 0x%x" , apu.sq1_sweep_period ()));
			imgui::text(ui, string::format(tmem, "SQ1 Sweep Negate: 0x%x" , apu.sq1_sweep_negate ()));
			imgui::text(ui, string::format(tmem, "SQ1 Sweep Shift: 0x%x"  , apu.sq1_sweep_shift  ()));
			imgui::text(ui, string::format(tmem, "SQ1 Duty: 0x%x"         , apu.sq1_duty         ()));
			imgui::text(ui, string::format(tmem, "SQ1 Length Load: 0x%x"  , apu.sq1_length_load  ()));
			imgui::text(ui, string::format(tmem, "SQ1 Length Enable: 0x%x", apu.sq1_length_enable()));
			imgui::text(ui, string::format(tmem, "SQ1 Env Add: 0x%x"      , apu.sq1_env_add      ()));
			imgui::text(ui, string::format(tmem, "SQ1 Env Period: 0x%x"   , apu.sq1_env_period   ()));
			imgui::text(ui, string::format(tmem, "SQ1 Freq Lo: 0x%x"      , apu.sq1_freq_lo      ()));
			imgui::text(ui, string::format(tmem, "SQ1 Freq Hi: 0x%x"      , apu.sq1_freq_hi      ()));
			imgui::text(ui, string::format(tmem, "SQ1 Freq: 0x%x"         , apu.sq1_freq         ()));
			imgui::text(ui, string::format(tmem, "SQ1 Trigger: 0x%x"      , apu.sq1_trigger      ()));
		}
		imgui::endChild(ui);
		if (dbg.header_info) {
			if (imgui::collapsingHeader(ui, "Cartridge Header Info", {.default_open = false})) {
				String title    = (String)&dbg.header_info.title;
				String licensee = (String)&dbg.header_info.new_licensee_code;
				ZString cart_type = (ZString)cartridge_type::CART_TYPE_DATA[dbg.header_info.cartridge_type].readable_name;
				imgui :: text (ui , string::format(tmem , "Entry Point: 0x%x"       , dbg      .header_info.entry_point               ) ) ;
				imgui :: text (ui , string::format(tmem , "Title: %s"               , title                                           ) ) ;
				imgui :: text (ui , string::format(tmem , "CGB Flag: 0x%x"          , dbg      .header_info.cgb_flag                  ) ) ;
				imgui :: text (ui , string::format(tmem , "New Licensee Code: %s"   , licensee == "\x00\x00" ? "N/A" : licensee       ) ) ;
				imgui :: text (ui , string::format(tmem , "SGB Flag: 0x%x"          , dbg      .header_info.sgb_flag                  ) ) ;
				imgui :: text (ui , string::format(tmem , "Cartridge Type: 0x%x %s" , dbg      .header_info.cartridge_type, cart_type ) ) ;
				imgui :: text (ui , string::format(tmem , "ROM Size: 0x%x"          , dbg      .header_info.rom_size                  ) ) ;
				imgui :: text (ui , string::format(tmem , "RAM Size: 0x%x"          , dbg      .header_info.ram_size                  ) ) ;
				imgui :: text (ui , string::format(tmem , "Destination Code: 0x%x"  , dbg      .header_info.destination_code          ) ) ;
				imgui :: text (ui , string::format(tmem , "Old Licensee Code: 0x%x" , dbg      .header_info.old_licensee_code         ) ) ;
				imgui :: text (ui , string::format(tmem , "Mask ROM Version: 0x%x"  , dbg      .header_info.mask_rom_version_number   ) ) ;
				imgui :: text (ui , string::format(tmem , "Header Checksum: 0x%x"   , dbg      .header_info.header_checksum           ) ) ;
				imgui :: text (ui , string::format(tmem , "Global Checksum: 0x%04X" , dbg      .header_info.global_checksum()         ) ) ;
			}
		}
	}
	imgui::end(ui);
}