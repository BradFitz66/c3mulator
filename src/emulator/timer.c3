module emulator::timer;
import emulator::cpu;
import emulator::memory;
import emulator::interrupts;

const ushort[4] TAC_DIVIDER_BITS = {9, 3, 5, 7};

struct TimerState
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
}

struct Timer
{
	TimerState state;
	Cpu* cpu;
}

fn Timer* Timer.init(Timer* timer, Cpu* cpu){
	timer.state={
		.registers = 0,
		.interrupt_sysclk = 0xABCC,
		.div = 0xAB,
		.interrupt_delay = 0,
		.reload_cycle = false
	};
	timer.cpu = cpu;
	return timer;
}

fn bool timer_signal(ushort sysclk, char tac)
{
	return (tac & 0x04) != 0 && (sysclk & (1 << TAC_DIVIDER_BITS[tac & 0x03])) != 0;
}

fn void Timer.check_clock_edges(Timer* timer, ushort prev_sysclk){
	char div_prev = timer.state.div;
	char div_bit_4_prev = (char)memory::check_bit(div_prev, 4);

	timer.state.div = (char)(timer.state.interrupt_sysclk >> 8);

	char div_bit_4_now = (char)memory::check_bit(timer.state.div, 4);
	if (div_bit_4_prev == 1 && div_bit_4_now == 0) {
		timer.cpu.apu.counter_tick();
	}

	if (timer_signal(prev_sysclk, timer.state.tac) && !timer_signal(timer.state.interrupt_sysclk, timer.state.tac)) {
		timer.tick_tima();
	}
}

fn void Timer.advance(Timer* timer, char cycles, Cpu* cpu){
	if(cpu.halt_state == CPU_STOPPED){
		return;
	}

	for (char i = 0; i < cycles; i++) {
		timer.state.reload_cycle = false;
		if (timer.state.interrupt_delay > 0) {
			timer.state.interrupt_delay--;
			if (timer.state.interrupt_delay == 0) {
				timer.state.tima = timer.state.tma;
				timer.state.reload_cycle = true;
				interrupts::interrupt_raise_flag(cpu, TIMER);
			}
		}
		ushort prev_sysclk = timer.state.interrupt_sysclk;
		timer.state.interrupt_sysclk++;
		timer.check_clock_edges(prev_sysclk);
	}
}

fn void Timer.write_div(Timer* timer, char value){
	ushort prev_sysclk = timer.state.interrupt_sysclk;
	timer.state.interrupt_sysclk = 0;
	timer.check_clock_edges(prev_sysclk);
}

fn void Timer.write_tima(Timer* timer, char value)
{
	if (timer.state.reload_cycle) return;
	timer.state.tima = value;
	timer.state.interrupt_delay = 0;
}

fn void Timer.write_tma(Timer* timer, char value)
{
	timer.state.tma = value;
	if (timer.state.reload_cycle) timer.state.tima = value;
}

fn void Timer.write_tac(Timer* timer, char value)
{
	bool previous_signal = timer_signal(timer.state.interrupt_sysclk, timer.state.tac);
	timer.state.tac = value & 0x07;
	if (previous_signal && !timer_signal(timer.state.interrupt_sysclk, timer.state.tac)) {
		timer.tick_tima();
	}
}

fn void Timer.tick_tima(Timer* timer){
	if (timer.state.tima < 255){
		timer.state.tima++;
	}
	else{
		timer.state.tima = 0;
		timer.state.interrupt_delay = 4;
	}
}