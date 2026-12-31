module emulator::timer;
import emulator::cpu;
import emulator::memory;
import emulator::interrupts;

const ushort[4] TAC_DIVIDER_BITS = {9, 3, 5, 7};

struct Timer
{
	union {
		uint registers;
		struct {
			char div;
			char tima;
			char tma;
			char tac;
		}
	}
	ushort interrupt_sysclk;
	char interrupt_delay;
	bool reload_cycle;
	Cpu* cpu;
}

fn Timer* Timer.init(Timer* timer, Cpu* cpu){
	timer.registers = 0;
	timer.interrupt_sysclk = 0xABCC;
	timer.div = 0xAB;
	timer.interrupt_delay = 0;
	timer.reload_cycle = false;
	timer.cpu = cpu;
	return timer;
}

fn bool timer_signal(ushort sysclk, char tac)
{
	return (tac & 0x04) != 0 && (sysclk & (1 << TAC_DIVIDER_BITS[tac & 0x03])) != 0;
}

fn void Timer.check_clock_edges(Timer* timer, ushort prev_sysclk){
	char div_prev = timer.div;
	char div_bit_4_prev = (char)memory::check_bit(div_prev, 4);

	timer.div = (char)(timer.interrupt_sysclk >> 8);

	char div_bit_4_now = (char)memory::check_bit(timer.div, 4);
	if (div_bit_4_prev == 1 && div_bit_4_now == 0) {
		timer.cpu.apu.counter_tick();
	}

	if (timer_signal(prev_sysclk, timer.tac) && !timer_signal(timer.interrupt_sysclk, timer.tac)) {
		timer.tick_tima();
	}
}

fn void Timer.advance(Timer* timer, char cycles, Cpu* cpu){
	if(cpu.halt_state == CPU_STOPPED){
		return;
	}

	for (char i = 0; i < cycles; i++) {
		timer.reload_cycle = false;
		if (timer.interrupt_delay > 0) {
			timer.interrupt_delay--;
			if (timer.interrupt_delay == 0) {
				timer.tima = timer.tma;
				timer.reload_cycle = true;
				interrupts::interrupt_raise_flag(cpu, TIMER);
			}
		}
		ushort prev_sysclk = timer.interrupt_sysclk;
		timer.interrupt_sysclk++;
		timer.check_clock_edges(prev_sysclk);
	}
}

fn void Timer.write_div(Timer* timer, char value){
	ushort prev_sysclk = timer.interrupt_sysclk;
	timer.interrupt_sysclk = 0;
	timer.check_clock_edges(prev_sysclk);
}

fn void Timer.write_tima(Timer* timer, char value)
{
	if (timer.reload_cycle) return;
	timer.tima = value;
	timer.interrupt_delay = 0;
}

fn void Timer.write_tma(Timer* timer, char value)
{
	timer.tma = value;
	if (timer.reload_cycle) timer.tima = value;
}

fn void Timer.write_tac(Timer* timer, char value)
{
	bool previous_signal = timer_signal(timer.interrupt_sysclk, timer.tac);
	timer.tac = value & 0x07;
	if (previous_signal && !timer_signal(timer.interrupt_sysclk, timer.tac)) {
		timer.tick_tima();
	}
}

fn void Timer.tick_tima(Timer* timer){
	if (timer.tima < 255){
		timer.tima++;
	}
	else{
		timer.tima = 0;
		timer.interrupt_delay = 4;
	}
}