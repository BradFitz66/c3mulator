# C3mulator

An actually (somewhat) working gameboy emulator written in C3.
Can run tetris, dr mario, solar striker, links awakening, and super mario land
Will load ROMs with unsupported types, though they may not run correctly. I have experienced hardlocks when loading ROMs like Pokemon Red, forcing a restart of the program. 

Controls:

Directional Pad: WASD

A/B = LShift/Space

Start/Selext = Z/X

Pause/Unpause = P

Step one tick while paused = N


# Features
* A basic debugger (visualises memory, CPU state, APU state, current CPU instruction, and has breakpoints)
* Save states (probably buggy, seemed to work fine for me)
* CPU, memory bus, and memory bank emulation (MCB1, MCB3, and MCB5 supported, but only for ROM banking and SRAM. No RTC emulation yet)
* A very crusty and not feature complete imgui binding w/ SDL3 support.
* APU emulation (definitely not accurate, but it works. No noise channel emulation yet)

# Accuracy
lol. lmao. (it passes the cpu instrs blargg test atleast!)

# Disclaimer
Pretty much just a port of https://www.youtube.com/@drudgerist 's excellent "How To Write An Emulator" series. I've expanded on it via better memory bank controller emulation, a custom debugger, and save states. There's also some differences in how stuff like how the CPU registers are defined which mostly comes down to syntax sugar available in C3.

# Screenshots
<img width="1277" height="714" alt="image" src="https://github.com/user-attachments/assets/435d0960-f016-4c31-81b5-d62554187db1" />
<img width="790" height="692" alt="image" src="https://github.com/user-attachments/assets/03d96fd1-d7fb-4c63-8147-51df8b7db4de" />
