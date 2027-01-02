module emulator::apu;
import emulator::memory;
import std::math;
import std::io;
import sdl3;

macro to_float_sample(sample) => (((float)sample/15) * -2.0f)+1.0f;
const ushort   APU_SAMPLE_RATE           = 48000;
const uint     APU_CLOCK_RATE            = 4_194_304; 
const ushort   APU_OUT_SAMPLES_PER_FRAME = APU_SAMPLE_RATE / 60;
const int      APU_MAX_QUEUED_BYTES      = APU_SAMPLE_RATE / 10 * 2 * float::size;
const int      APU_CUSHION_CHUNKS        = 3; 
const char[32] APU_SQ1_DUTY_CYCLES = {
	0, 0, 0, 0, 0, 0, 0, 1,
	1, 0, 0, 0, 0, 0, 0, 1,
	1, 0, 0, 0, 0, 1, 1, 1,
	0, 1, 1, 1, 1, 1, 1, 0,
};
const char[4] APU_WAVE_VOLUME_SHIFTS = {4,0,1,2};

const char[5] READ_OR_TABLE_NR1 = {0x80, 0x3F, 0x00, 0xFF, 0xBF};
const char[5] READ_OR_TABLE_NR2 = {0xFF, 0x3F, 0x00, 0xFF, 0xBF};
const char[5] READ_OR_TABLE_NR3 = {0x7F, 0xFF, 0x9F, 0xFF, 0xBF};
const char[5] READ_OR_TABLE_NR4 = {0xFF, 0xFF, 0x00, 0x00, 0xBF};
const char[3] READ_OR_TABLE_NR5 = {0x0 , 0x0 , 0x70            };



//Corresponds to memory values 0xFF10 - 0xFF14 for NR1-NR5
struct ApuRegisters{
	char[5] nr1;
	char[5] nr2;
	char[5] nr3;
	char[5] nr4;
	char[3] nr5;
}



struct Apu {
	ApuRegisters* regs;
	bool sq1_sweep_enabled;
	char clock_counter;

	char sq1_phase;
	char sq1_env_vol;
	char sq1_env_counter;
	char sq1_sweep_counter;
	char sq1_sample_latest;
	char sq1_length_counter;

	char sq2_phase;
	char sq2_env_vol;
	char sq2_env_counter;
	char sq2_sample_latest;
	char sq2_length_counter;


	char wave_sample_latest;

	char[16] wave_table;
	ushort sq1_freq_counter;
	ushort sq2_freq_counter;
	ushort sq1_sweep_freq;
	ushort sq2_sweep_freq;
	ushort wave_freq_counter;
	ushort wave_length_counter;
	ushort out_sample_latest;
	ushort out_samples_index;
	ushort wave_position;

	

	float[APU_OUT_SAMPLES_PER_FRAME*2] out_samples;
	uint out_accum;
	SdlAudioStream* audio_stream;
}

macro char Apu.volume_left (Apu* apu) => (apu.regs.nr5[0] & 0b01110000) >> 4;
macro char Apu.volume_right(Apu* apu) => (apu.regs.nr5[0] & 0b00000111);

macro char Apu.status_sq1  (Apu* apu) => (apu.regs.nr5[2] & 0b00000001);
macro char Apu.status_sq2  (Apu* apu) => (apu.regs.nr5[2] & 0b00000010) >> 1;
macro char Apu.status_wave (Apu* apu) => (apu.regs.nr5[2] & 0b00000100) >> 2;
macro char Apu.enable_sq1_left (Apu* apu) => (apu.regs.nr5[1] & 0b00010000)>>4;
macro char Apu.enable_sq1_right(Apu* apu) => (apu.regs.nr5[1] & 0b00000001);
macro char Apu.enable_sq2_right(Apu* apu) => (apu.regs.nr5[1] & 0b00000010) >> 1;
macro char Apu.enable_sq2_left (Apu* apu) => (apu.regs.nr5[1] & 0b00100000)>>5;
macro char Apu.enable_wave_left (Apu* apu) => (apu.regs.nr5[1] & 0b01000000)>>6;
macro char Apu.enable_wave_right(Apu* apu) => (apu.regs.nr5[1] & 0b00000100) >> 2;


macro char Apu.power_status(Apu* apu) => (apu.regs.nr5[2] >> 7);

macro bool Apu.sq1_dac_power      (Apu* apu) => (apu.regs.nr1[2] & 0b11111000) != 0;
macro char Apu.sq1_env_volume     (Apu* apu) => (apu.regs.nr1[2] >>4);
macro char Apu.sq1_sweep_period   (Apu* apu) => (apu.regs.nr1[0] & 0b01110000) >> 4;
macro char Apu.sq1_sweep_negate   (Apu* apu) => (apu.regs.nr1[0] & 0b00001000) >> 3;
macro char Apu.sq1_sweep_shift    (Apu* apu) => (apu.regs.nr1[0] & 0b00000111);
macro char Apu.sq1_duty           (Apu* apu) => (apu.regs.nr1[1] & 0b11000000) >> 6;
macro char Apu.sq1_length_load    (Apu* apu) => (apu.regs.nr1[1] & 0b00111111);
macro char Apu.sq1_length_enable  (Apu* apu) => (apu.regs.nr1[4] & 0b01000000) >> 6;
macro char Apu.sq1_env_add        (Apu* apu) => (apu.regs.nr1[2] & 0b00001000) >> 3;
macro char Apu.sq1_env_period     (Apu* apu) => (apu.regs.nr1[2] & 0b00000111);
macro char Apu.sq1_freq_lo        (Apu* apu) => (apu.regs.nr1[3]);
macro char Apu.sq1_freq_hi        (Apu* apu) => (apu.regs.nr1[4] & 0b00000111);
macro ushort Apu.sq1_freq         (Apu* apu) => (ushort)(((ushort)apu.sq1_freq_hi() << 8) | (ushort)apu.sq1_freq_lo());
macro char Apu.sq1_trigger        (Apu* apu) => (apu.regs.nr1[4] >> 7);

macro bool Apu.sq2_dac_power      (Apu* apu) => (apu.regs.nr2[2] & 0b11111000) != 0;
macro char Apu.sq2_env_volume     (Apu* apu) => (apu.regs.nr2[2] >>4);
macro char Apu.sq2_duty           (Apu* apu) => (apu.regs.nr2[1] & 0b11000000) >> 6;
macro char Apu.sq2_length_load    (Apu* apu) => (apu.regs.nr2[1] & 0b00111111);
macro char Apu.sq2_length_enable  (Apu* apu) => (apu.regs.nr2[4] & 0b01000000) >> 6;
macro char Apu.sq2_env_add        (Apu* apu) => (apu.regs.nr2[2] & 0b00001000) >> 3;
macro char Apu.sq2_env_period     (Apu* apu) => (apu.regs.nr2[2] & 0b00000111);
macro char Apu.sq2_freq_lo        (Apu* apu) => (apu.regs.nr2[3]);
macro char Apu.sq2_freq_hi        (Apu* apu) => (apu.regs.nr2[4] & 0b00000111);
macro ushort Apu.sq2_freq         (Apu* apu) => (ushort)(((ushort)apu.sq2_freq_hi() << 8) | (ushort)apu.sq2_freq_lo());
macro char Apu.sq2_trigger        (Apu* apu) => (apu.regs.nr2[4] >> 7);

macro char Apu.wave_dac_power        (Apu* apu) => (apu.regs.nr3[0] & 0b10000000) >> 7;
macro char Apu.wave_length_load      (Apu* apu) => (apu.regs.nr3[1]);
macro char Apu.wave_volume_code      (Apu* apu) => (apu.regs.nr3[2] & 0b01100000) >> 5;
macro char Apu.wave_trigger          (Apu* apu) => (apu.regs.nr3[4] >> 7);
macro char Apu.wave_length_enable    (Apu* apu) => (apu.regs.nr3[4] & 0b01000000) >> 6;
macro char Apu.wave_freq_hi          (Apu* apu) => (apu.regs.nr3[4] & 0b00000111);
macro char Apu.wave_freq_lo          (Apu* apu) => (apu.regs.nr3[3]);
macro ushort Apu.wave_freq           (Apu* apu) => (ushort)(((ushort)apu.wave_freq_hi() << 8) | (ushort)apu.wave_freq_lo());
macro void Apu.set_wave_trigger      (Apu* apu, char value) => (apu.regs.nr3[4] = ((apu.regs.nr3[4] & 0b01111111) | ((value << 7))));


macro void Apu.set_sq1_trigger     (Apu* apu, char value) => (apu.regs.nr1[4] = ((apu.regs.nr1[4] & 0b01111111) | ((value << 7))));
macro void Apu.set_sq2_trigger     (Apu* apu, char value) => (apu.regs.nr2[4] = ((apu.regs.nr2[4] & 0b01111111) | ((value << 7))));
macro void Apu.set_apu_status_sq1  (Apu* apu, char value) => (apu.regs.nr5[2] = ((apu.regs.nr5[2] & 0b11111110) | ( value      )));
macro void Apu.set_apu_status_sq2  (Apu* apu, char value) => (apu.regs.nr5[2] = ((apu.regs.nr5[2] & 0b11111101) | ((value) << 1)));
macro void Apu.set_apu_status_wave (Apu* apu, char value) => (apu.regs.nr5[2] = ((apu.regs.nr5[2] & 0b11111011) | ((value) << 2)));

fn Apu* Apu.init(Apu* apu, Memory* memory){
	SdlAudioSpec spec;
	spec.channels = 2;
	spec.freq = APU_SAMPLE_RATE;
	spec.format = F32;

	apu.regs = (ApuRegisters*)&memory.data[0xFF10];
	apu.wave_table = {
		0x84, 0x40, 0x43, 0xAA,
		0x2D, 0x7B, 0x92, 0x3C,
		0x60, 0x59, 0x59, 0x80,
		0x2E, 0xDA, 0x00, 0x00
	};
	apu.audio_stream = sdl3::openAudioDeviceStream(sdl3::AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, null, null);
	if(!apu.audio_stream){
		io::eprintf("Failed to open audio stream\n");
		return null;
	}

	sdl3::resumeAudioStreamDevice(apu.audio_stream);

	return apu;
}

fn void Apu.reset(Apu* apu, Memory* memory){
	apu.regs.nr1[0] = 0;
	apu.regs.nr1[1] = 0xBF;
	apu.regs.nr1[2] = 0xF3;
	apu.regs.nr1[3] = 0xC1;
	apu.regs.nr1[4] = 0x07;
	apu.regs.nr2 = {};
	apu.regs.nr3 = {};
	apu.regs.nr4 = {};
	apu.regs.nr5[0] = 0x77;
	apu.regs.nr5[1] = 0xF3;
	apu.regs.nr5[2] = 0x81;

	apu.wave_table = {
		0x84, 0x40, 0x43, 0xAA,
		0x2D, 0x7B, 0x92, 0x3C,
		0x60, 0x59, 0x59, 0x80,
		0x2E, 0xDA, 0x00, 0x00
	};
	apu.sq1_length_counter = 0;
	apu.sq1_env_vol = 0;
	apu.sq1_env_counter = 0;
	apu.sq1_sweep_freq = 0;
	apu.sq1_sweep_counter = 0;
	apu.sq1_sweep_enabled = false;
	apu.sq1_freq_counter = 0;
	apu.sq1_phase = 0;
	apu.clock_counter = 0;
	apu.sq2_length_counter = 0;
	apu.sq2_env_vol = 0;
	apu.sq2_env_counter = 0;
	apu.sq2_freq_counter = 0;
	apu.sq2_phase = 0;
	apu.sq2_sample_latest = 0;
	apu.wave_length_counter = 0;
	apu.wave_freq_counter = 0;
	apu.wave_position = 0;
	apu.wave_sample_latest = 0;

}

fn char Apu.read(Apu* apu, ushort address, Memory* memory){
	switch(address){
		case 0xFF10..0xFF14:
			ushort reg_idx = address - 0xFF10;
			return apu.regs.nr1[reg_idx] | READ_OR_TABLE_NR1[reg_idx];
		case 0xFF15..0xFF19:
			ushort reg_idx = address - 0xFF15;
			return apu.regs.nr2[reg_idx] | READ_OR_TABLE_NR2[reg_idx];
		case 0xFF1A..0xFF1E:
			ushort reg_idx = address - 0xFF1A;
			return apu.regs.nr3[reg_idx] | READ_OR_TABLE_NR3[reg_idx];
		case 0xFF1F..0xFF23:
			ushort reg_idx = address - 0xFF1F;
			return apu.regs.nr4[reg_idx] | READ_OR_TABLE_NR4[reg_idx];
		case 0xFF24..0xFF26:
			ushort reg_idx = address - 0xFF24;
			return apu.regs.nr5[reg_idx] | READ_OR_TABLE_NR5[reg_idx];
		case 0xFF30..0xFF3F:
			ushort reg_idx = address - 0xFF30;
			return apu.wave_table[reg_idx];
	}
	return 0xFF;
}

fn void Apu.write(Apu* apu, ushort address, char value, Memory* memory){
	if (address >= 0xFF30 && address <= 0xFF3F){
		ushort reg_idx = address - 0xFF30;
		apu.wave_table[reg_idx] = value;
	}

	if (address != 0xFF26 && !apu.power_status()) return;

	switch(address){
		case 0xFF10:
			apu.regs.nr1[0] = value;
			break;
		case 0xFF11:
			apu.regs.nr1[1] = value;
			apu.sq1_length_counter = 64 - apu.sq1_length_load();
			break;
		case 0xFF12:
			apu.regs.nr1[2] = value;
			apu.sq1_env_counter = apu.sq1_env_period() > 0 ? apu.sq1_env_period() : 8;
			if(!apu.sq1_dac_power()){
				apu.set_apu_status_sq1(0);
			}
			break;
		case 0xFF13:
			apu.regs.nr1[3] = value;
			break;
		case 0xFF14:
			bool length_enable_prev = apu.sq1_length_enable()==1;
			apu.regs.nr1[4] = value;
			bool length_enable_now = !length_enable_prev && apu.sq1_length_enable()==1;
			bool first_half_of_frame_clock = apu.clock_counter % 2 == 0;
			bool triggered = apu.sq1_trigger()==1;
			if(triggered){
				apu.set_sq1_trigger(0);
				apu.sq1_freq_counter = 4 * (2048 - apu.sq1_freq());
				apu.sq1_env_vol = apu.sq1_env_volume();
				apu.sq1_env_counter = apu.sq1_env_period() > 0 ? apu.sq1_env_period() : 8;
				apu.sq1_sweep_freq = apu.sq1_freq();
				apu.sq1_sweep_counter = apu.sq1_sweep_period() > 0 ? apu.sq1_sweep_period() : 8;
				apu.sq1_sweep_enabled = apu.sq1_sweep_period() != 0 || apu.sq1_sweep_shift() != 0;
				if(apu.sq1_length_counter==0){
					apu.set_sq1_trigger(0);
					apu.sq1_length_counter = 64;
				}

				apu.set_apu_status_sq1((char)apu.sq1_dac_power());
				if(apu.sq1_sweep_shift()!=0){
					apu.calculate_sq1_sweep(false);
				}
				if(length_enable_now){
					apu.clock_sq1_length();
				}
			}
			else if (apu.sq1_length_counter > 0 && length_enable_now && first_half_of_frame_clock){
				apu.clock_sq1_length();
			}
			break;
		case 0xFF15:
			apu.regs.nr2[0] = value;
			break;
		case 0xFF16:
			apu.regs.nr2[1] = value;
			apu.sq2_length_counter = 64 - apu.sq2_length_load();
			break;
		case 0xFF17:
			apu.regs.nr2[2] = value;
			apu.sq2_env_vol = apu.sq2_env_volume();
			apu.sq2_env_counter = apu.sq2_env_period() > 0 ? apu.sq2_env_period() : 8;
			if(!apu.sq2_dac_power()){
				apu.set_apu_status_sq2(0);
			}
			break;
		case 0xFF18:
			apu.regs.nr2[3] = value;
			break;
		case 0xFF19:
			bool length_enable_prev_sq2 = apu.sq2_length_enable()==1;
			apu.regs.nr2[4] = value;
			bool length_enable_now_sq2 = !length_enable_prev_sq2 && apu.sq2_length_enable()==1;
			bool first_half_of_frame_clock_sq2 = apu.clock_counter % 2 == 0;
			bool triggered_sq2 = apu.sq2_trigger()==1;
			if(triggered_sq2){
				apu.set_sq2_trigger(0);
				apu.sq2_freq_counter = 4 * (2048 - apu.sq2_freq());
				apu.sq2_env_vol = apu.sq2_env_volume();
				apu.sq2_env_counter = apu.sq2_env_period() > 0 ? apu.sq2_env_period() : 8;
				if(apu.sq2_length_counter==0){
					apu.set_sq2_trigger(0);
					apu.sq2_length_counter = 64;
				}

				apu.set_apu_status_sq2((char)apu.sq2_dac_power());

				if(length_enable_now_sq2){
					apu.clock_sq2_length();
				}
			}
			else if (apu.sq2_length_counter > 0 && length_enable_now_sq2 && first_half_of_frame_clock_sq2){
				apu.clock_sq2_length();
			}
			break;
		case 0xFF1A:
			apu.regs.nr3[0] = value;
			if(apu.wave_dac_power() == 0){
				apu.set_apu_status_wave(0);
			}
			break;
		case 0xFF1B:
			apu.regs.nr3[1] = value;
			apu.wave_length_counter = 256 - value;
			break;
		case 0xFF1C:
			apu.regs.nr3[2] = value;
			break;
		case 0xFF1D:
			apu.regs.nr3[3] = value;
			break;
		case 0xFF1E:
			apu.regs.nr3[4] = value;
			if(apu.wave_trigger()==1){
				apu.set_wave_trigger(0);
				if(apu.wave_length_counter==0){
					apu.wave_length_counter = 256;
				}
				apu.set_apu_status_wave(apu.wave_dac_power());
				apu.wave_freq_counter = 2*(2048 - apu.wave_freq());
				apu.wave_position = 1;
			}
			break;
		case 0xFF24:
			apu.regs.nr5[0] = value;
			break;
		case 0xFF25:
			apu.regs.nr5[1] = value;
			break;
		case 0xFF26:
			bool prev_power_status = apu.power_status()==1;
			apu.regs.nr5[2] = (value & 0b10000000) | (apu.regs.nr5[2] & 0b00001111);
			bool now_power_status = apu.power_status()==1;
			if(prev_power_status && !now_power_status){
				apu.regs.nr1 = {};
				apu.regs.nr2 = {};
				apu.regs.nr3 = {};
				apu.regs.nr4 = {};
				apu.regs.nr5 = {};
				apu.sq1_length_counter = 0;
				apu.sq1_env_vol = 0;
				apu.sq1_env_counter = 0;
				apu.sq1_sweep_freq = 0;
				apu.sq1_sweep_counter = 0;
				apu.sq1_sweep_enabled = false;
				apu.sq2_length_counter = 0;
				apu.sq2_env_vol = 0;
				apu.sq2_env_counter = 0;
				apu.sq2_freq_counter = 0;
				apu.sq2_phase = 0;
				apu.sq2_sample_latest = 0;
			}
			break;
	}

}

fn void Apu.tick(Apu* apu, char cycles){
	for(char i = 0; i < cycles; i++){
		apu.sq1_freq_counter --;
		apu.sq2_freq_counter --;
		apu.wave_freq_counter --;
		if(apu.sq1_freq_counter == 0){
			apu.sq1_freq_counter = 4 * (2048 - apu.sq1_freq());
			apu.sq1_phase = (apu.sq1_phase + 1) % 8;
		}
		if(apu.sq2_freq_counter == 0){
			apu.sq2_freq_counter = 4 * (2048 - apu.sq2_freq());
			apu.sq2_phase = (apu.sq2_phase + 1) % 8;
		}
		if(apu.wave_freq_counter == 0){
			apu.wave_freq_counter = 2 * (2048 - apu.wave_freq());
			apu.wave_position = (apu.wave_position + 1) % 32;
		}


		if (i%4 == 0){
			if(apu.status_sq1()){
				char duty_index = (apu.sq1_duty() * 8) + apu.sq1_phase;
				apu.sq1_sample_latest = (char)(APU_SQ1_DUTY_CYCLES[duty_index] * apu.sq1_env_vol);
			}
			else{
				apu.sq1_sample_latest = 0;
			}
			if(apu.status_sq2()){
				char duty_index = (apu.sq2_duty() * 8) + apu.sq2_phase;
				apu.sq2_sample_latest = (char)(APU_SQ1_DUTY_CYCLES[duty_index] * apu.sq2_env_vol);
			}
			else{
				apu.sq2_sample_latest = 0;
			}
			if(apu.status_wave() && apu.wave_dac_power()){
				bool lo = apu.wave_position % 2 == 1;
				char sample = lo ? apu.wave_table[apu.wave_position / 2] & 0x0F : (apu.wave_table[apu.wave_position / 2] >> 4);
				char vol_shift = APU_WAVE_VOLUME_SHIFTS[apu.wave_volume_code()];
				apu.wave_sample_latest = sample >> vol_shift;

			}
			else{
				apu.wave_sample_latest = 0;
			}
		}

		apu.out_accum += APU_SAMPLE_RATE;
		if(apu.out_accum >= APU_CLOCK_RATE){
			apu.out_accum -= APU_CLOCK_RATE;
			float sampleL=0;
			float sampleR=0;
			float sq1_sample = 0;
			float sq2_sample = 0;
			float wave_sample = 0;
			
			sq1_sample = apu.status_sq1() ? to_float_sample(apu.sq1_sample_latest) : 0;
			sq2_sample = apu.status_sq2() ? to_float_sample(apu.sq2_sample_latest) : 0;
			wave_sample = apu.status_wave() ? to_float_sample(apu.wave_sample_latest) : 0;

			if(apu.enable_sq1_left()){
				sampleL += sq1_sample;
			}	
			if(apu.enable_sq1_right()){
				sampleR += sq1_sample;
			}
			if(apu.enable_sq2_left()){
				sampleL += sq2_sample;
			}	
			if(apu.enable_sq2_right()){
				sampleR += sq2_sample;
			}
			if(apu.enable_wave_left()){
				sampleL += wave_sample;
			}
			if(apu.enable_wave_right()){
				sampleR += wave_sample;
			}
			

			float volL = ((float)apu.volume_left()+1) / 8.0f;
			float volR = ((float)apu.volume_right()+1) / 8.0f;

			apu.out_samples[apu.out_samples_index++] = (sampleL*volL/4.0f);
			apu.out_samples[apu.out_samples_index++] = (sampleR*volR/4.0f);
		}

		if(apu.out_samples_index == 1600){
			apu.on_frame_end();
			apu.out_samples_index = 0;
		}
	}
}

fn void Apu.shutdown(Apu* apu){
	sdl3::destroyAudioStream(apu.audio_stream);
	apu.audio_stream = null;
}

fn void Apu.on_frame_end(Apu* apu){
	int queued = sdl3::getAudioStreamQueued(apu.audio_stream);
	if(queued > APU_MAX_QUEUED_BYTES) return;

	if(queued == 0){
		float[APU_OUT_SAMPLES_PER_FRAME*2] silence = {};
		for(int i = 0; i < APU_CUSHION_CHUNKS; i++){
			sdl3::putAudioStreamData(apu.audio_stream, &silence, $Typeof(silence)::size);
		}
	}

	sdl3::putAudioStreamData(apu.audio_stream, &apu.out_samples, float::size * apu.out_samples_index);
}

fn void Apu.clock_sq1_length(Apu* apu){
	apu.sq1_length_counter -= 1;
	if(apu.sq1_length_counter == 0){
		apu.set_apu_status_sq1(0);
	}
}

fn void Apu.clock_sq2_length(Apu* apu){
	apu.sq2_length_counter -= 1;
	if(apu.sq2_length_counter == 0){
		apu.set_apu_status_sq2(0);
	}
}

fn void Apu.clock_wave_length(Apu* apu){
	apu.wave_length_counter -= 1;
	if(apu.wave_length_counter == 0){
		apu.set_apu_status_wave(0);
	}
}

fn void Apu.calculate_sq1_sweep(Apu* apu, bool write){
	ushort freq_sweep = apu.sq1_sweep_freq >> apu.sq1_sweep_shift();
	if(apu.sq1_sweep_negate() == 1){
		freq_sweep = -freq_sweep;
	}
	ushort new_freq = apu.sq1_sweep_freq + freq_sweep;
	if(new_freq < 2048){
		if(write && new_freq < 2048){
			if(write && apu.sq1_sweep_shift() != 0){
				apu.sq1_sweep_freq = new_freq;
				apu.regs.nr1[3] = (char)new_freq;
				apu.regs.nr1[4] &= 0b11111000;
				apu.regs.nr1[4] |= (char)(new_freq >> 8);
			}
		}
	}
	else{
		apu.set_apu_status_sq1(0);
	}
}

fn void Apu.counter_tick(Apu* apu){
	apu.clock_counter = (apu.clock_counter + 1) % 8;
	if(apu.clock_counter % 2 == 0){
		if(apu.sq1_length_enable() == 1 && apu.sq1_length_counter > 0){
			apu.clock_sq1_length();
		}
		if(apu.sq2_length_enable() == 1 && apu.sq2_length_counter > 0){
			apu.clock_sq2_length();
		}
		if(apu.wave_length_enable() == 1 && apu.wave_length_counter > 0){
			apu.clock_wave_length();
		}
	}
	if(apu.status_sq1() == 1){
		if(apu.clock_counter==7 && apu.sq1_env_period() > 0){
			apu.sq1_env_counter -= 1;
			if(apu.sq1_env_counter == 0){
				apu.sq1_env_counter = apu.sq1_env_period();
				if(apu.sq1_env_add() == 1 && apu.sq1_env_vol < 15){
					apu.sq1_env_vol+=1;
				}
				else if (apu.sq1_env_add() == 0 && apu.sq1_env_vol > 0){
					apu.sq1_env_vol-=1;
				}
			}
		}
		if((apu.clock_counter==2 || apu.clock_counter==6) && apu.sq1_sweep_enabled && apu.sq1_sweep_period() != 0){
			apu.sq1_sweep_counter -= 1;
			if(apu.sq1_sweep_counter == 0){
				apu.sq1_sweep_counter = apu.sq1_sweep_period();
				apu.calculate_sq1_sweep(true);
				apu.calculate_sq1_sweep(false);
			}
		}
	}
	if(apu.status_sq2() == 1){
		if(apu.clock_counter==7 && apu.sq2_env_period() > 0){
			apu.sq2_env_counter -= 1;
			if(apu.sq2_env_counter == 0){
				apu.sq2_env_counter = apu.sq2_env_period();
				if(apu.sq2_env_add() == 1 && apu.sq2_env_vol < 15){
					apu.sq2_env_vol+=1;
				}
				else if (apu.sq2_env_add() == 0 && apu.sq2_env_vol > 0){
					apu.sq2_env_vol-=1;
				}
			}
		}
	}	
}